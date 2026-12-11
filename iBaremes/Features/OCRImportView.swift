import SwiftUI
import PhotosUI
import Photos
import ImageIO
import Vision
import VisionKit

struct ScannedGrade: Identifiable {
    var id = UUID()
    var gradeText: String
    var coefficientText: String
    var typeName: String
    var confidence: Double
    var include = true
}

struct RecognizedLine: Equatable {
    var text: String
    var confidence: Double
}

/// Runs Apple's on-device text recognizer. No image ever leaves the device.
enum GradeScanner {
    static func recognize(in image: UIImage) async throws -> [RecognizedLine] {
        guard let cgImage = image.cgImage else { return [] }
        let raw: [(String, Double)] = try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                var found: [(String, Double)] = []
                for observation in observations {
                    guard let candidate = observation.topCandidates(1).first else { continue }
                    found.append((candidate.string, Double(candidate.confidence)))
                }
                continuation.resume(returning: found)
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["fr-FR", "de-DE", "it-IT", "en-US"]
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: imageOrientation(image.imageOrientation), options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
        return raw.compactMap { text, confidence in
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : RecognizedLine(text: trimmed, confidence: confidence)
        }
    }
}

private func imageOrientation(_ orientation: UIImage.Orientation) -> CGImagePropertyOrientation {
    switch orientation {
    case .up: return .up
    case .down: return .down
    case .left: return .left
    case .right: return .right
    case .upMirrored: return .upMirrored
    case .downMirrored: return .downMirrored
    case .leftMirrored: return .leftMirrored
    case .rightMirrored: return .rightMirrored
    @unknown default: return .up
    }
}

/// Conservative parser: it proposes candidates, the reviewer corrects them.
enum GradeTextParser {
    static func candidates(
        from lines: [RecognizedLine],
        minimum: Double,
        maximum: Double,
        types: [AssessmentKind]
    ) -> [ScannedGrade] {
        var output: [ScannedGrade] = []
        for line in lines {
            let numbers = numericTokens(in: line.text)
            guard let gradeToken = numbers.first(where: { token in
                guard let value = value(of: token) else { return false }
                return value >= minimum - 0.0001 && value <= maximum + 0.0001
            }), let gradeValue = value(of: gradeToken) else { continue }
            guard gradeValue >= minimum - 0.0001, gradeValue <= maximum + 0.0001 else { continue }
            let type = types.first { line.text.range(of: $0.name, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            let coefficient = coefficient(in: line.text) ?? type?.coefficient ?? 1
            output.append(ScannedGrade(
                gradeText: normalized(gradeToken),
                coefficientText: normalizedNumber(coefficient),
                typeName: type?.name ?? types.first?.name ?? "Control",
                confidence: line.confidence
            ))
        }
        return output
    }

    static func numericTokens(in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: #"\d{1,3}(?:[.,]\d{1,2})?"#) else { return [] }
        let nsRange = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: nsRange).compactMap { match in
            Range(match.range, in: text).map { String(text[$0]) }
        }
    }

    static func value(of token: String) -> Double? {
        GradeInput.number(token)
    }

    private static func coefficient(in text: String) -> Double? {
        guard let regex = try? NSRegularExpression(
            pattern: #"(?:coef(?:ficient)?\.?|x|×)\s*[:=]?\s*(\d{1,2}(?:[.,]\d{1,2})?)"#,
            options: .caseInsensitive
        ) else { return nil }
        let nsRange = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: nsRange),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return GradeInput.number(String(text[range]))
    }

    private static func normalized(_ token: String) -> String {
        token.replacingOccurrences(of: ",", with: ".")
    }

    private static func normalizedNumber(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(value)
    }
}

struct DocumentScannerView: UIViewControllerRepresentable {
    var onComplete: ([UIImage]) -> Void
    var onCancel: () -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) { }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: DocumentScannerView
        init(parent: DocumentScannerView) { self.parent = parent }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            var images: [UIImage] = []
            for index in 0..<scan.pageCount { images.append(scan.imageOfPage(at: index)) }
            parent.onComplete(images)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            parent.onCancel()
        }
    }
}

struct OCRImportView: View {
    @ObservedObject var settings: AppSettings
    var onImport: ([ScannedGrade]) -> Void

    @State private var pickerItem: PhotosPickerItem?
    @State private var showingScanner = false
    @State private var isProcessing = false
    @State private var candidates: [ScannedGrade] = []
    @State private var hasScanned = false
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(settings.t("Import grades"))
                        .font(.system(.largeTitle, weight: .bold))
                        .tracking(-0.6)
                        .foregroundStyle(Brand.ink)
                    Text(settings.t("Scan a marked sheet, check the result, then add it."))
                        .font(.subheadline)
                        .foregroundStyle(Brand.secondaryInk)
                }

                sourceCard

                if isProcessing {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text(settings.t("Reading the image on this device"))
                            .font(.subheadline)
                            .foregroundStyle(Brand.secondaryInk)
                        Spacer()
                    }
                    .card()
                }

                if hasScanned && candidates.isEmpty && !isProcessing {
                    noResultsCard
                }

                if !candidates.isEmpty {
                    reviewSection
                }

                PrivacyFootnote(text: settings.t("Recognition runs on this device. The image is never saved or uploaded."))
            }
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .appBackground()
        .navigationTitle(settings.t("Scan"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: pickerItem) { _, newItem in
            guard let newItem else { return }
            Task { await loadAndRecognize(newItem) }
        }
        .sheet(isPresented: $showingScanner) {
            DocumentScannerView { images in
                showingScanner = false
                guard let first = images.first else { return }
                Task { await recognize(first) }
            } onCancel: {
                showingScanner = false
            }
            .ignoresSafeArea()
        }
        .alert(settings.t("Could not read the image"), isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button(settings.t("OK"), role: .cancel) { message = nil }
        } message: {
            Text(message ?? "")
        }
    }

    private var sourceCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                    sourceTile(title: settings.t("Choose image"), detail: settings.t("From Photos"), symbol: "photo")
                }
                .buttonStyle(.plain)

                Button { showingScanner = true } label: {
                    sourceTile(title: settings.t("Scan"), detail: settings.t("Use the camera"), symbol: "camera")
                }
                .buttonStyle(.plain)
                .disabled(!VNDocumentCameraViewController.isSupported)
                .opacity(VNDocumentCameraViewController.isSupported ? 1 : 0.45)
            }

            if !VNDocumentCameraViewController.isSupported {
                Text(settings.t("Document scanning needs a camera. Choose an image instead."))
                    .font(.footnote)
                    .foregroundStyle(Brand.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .card(padding: 14)
    }

    private func sourceTile(title: String, detail: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Brand.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.subheadline, weight: .semibold))
                    .foregroundStyle(Brand.ink)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Brand.secondaryInk)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Brand.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Brand.hairline, lineWidth: 1)
        )
    }

    private var noResultsCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(settings.t("No grades found"))
                .font(.system(.headline, weight: .semibold))
                .foregroundStyle(Brand.ink)
            Text(settings.t("Try a sharper photo with the grades clearly visible."))
                .font(.subheadline)
                .foregroundStyle(Brand.secondaryInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: settings.t("Recognized entries"), subtitle: settings.t("Check each value before adding it."))
            HStack {
                Text(settings.t("%d selected", includedCount))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Brand.secondaryInk)
                Spacer()
                if candidates.contains(where: { $0.confidence < 0.5 }) {
                    Label(settings.t("Highlighted rows need a check"), systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(Brand.warning)
                }
            }

            VStack(spacing: 0) {
                ForEach($candidates) { $candidate in
                    candidateRow(candidate: $candidate)
                    if candidate.id != candidates.last?.id {
                        Divider().overlay(Brand.hairline).padding(.leading, 16)
                    }
                }
            }
            .background(Brand.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Brand.hairline, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 18, x: 0, y: 8)

            Button(action: confirm) {
                Label(includedCount == 1 ? settings.t("Add 1 grade to the calculator") : settings.t("Add %d grades to the calculator", includedCount), systemImage: "checkmark")
            }
            .buttonStyle(BrandButtonStyle())
            .disabled(includedCount == 0)
            .opacity(includedCount == 0 ? 0.5 : 1)
        }
    }

    private var includedCount: Int { candidates.filter { $0.include }.count }

    private func candidateRow(candidate: Binding<ScannedGrade>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Menu {
                    ForEach(typeNames, id: \.self) { name in
                        Button(name) { candidate.wrappedValue.typeName = name }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(candidate.wrappedValue.typeName)
                            .font(.system(.subheadline, weight: .semibold))
                            .foregroundStyle(Brand.ink)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Brand.secondaryInk)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Brand.surfaceAlt, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .accessibilityLabel(settings.t("Assessment type"))

                if candidate.wrappedValue.confidence < 0.5 {
                    Text(settings.t("Check"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Brand.warning)
                }

                Spacer()

                Toggle("Include", isOn: candidate.include)
                    .labelsHidden()
                    .tint(Brand.accent)
            }

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: settings.t("Grade"))
                    TextField("0.0", text: candidate.gradeText)
                        .font(.system(.body, weight: .semibold))
                        .keyboardType(settings.values.scale == .letters ? .default : .decimalPad)
                        .field()
                        .accessibilityLabel(settings.t("Grade"))
                }
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: settings.t("Coefficient"))
                    TextField("1", text: candidate.coefficientText)
                        .font(.system(.body, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .keyboardType(.decimalPad)
                        .field()
                        .frame(width: 96)
                        .accessibilityLabel(settings.t("Coefficient"))
                }
            }
        }
        .padding(16)
        .background(candidate.wrappedValue.confidence < 0.5 ? Brand.warning.opacity(0.06) : Color.clear)
    }

    private var typeNames: [String] {
        var names = settings.values.assessments.map(\.name)
        for candidate in candidates where !names.contains(candidate.typeName) { names.append(candidate.typeName) }
        return names
    }

    private func loadAndRecognize(_ item: PhotosPickerItem) async {
        isProcessing = true
        defer { isProcessing = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
                message = settings.t("That file could not be opened as an image.")
                return
            }
            await recognize(image)
        } catch {
            message = error.localizedDescription
        }
    }

    private func recognize(_ image: UIImage) async {
        isProcessing = true
        hasScanned = false
        defer { isProcessing = false }
        do {
            let lines = try await GradeScanner.recognize(in: image)
            candidates = GradeTextParser.candidates(
                from: lines,
                minimum: settings.values.minimum,
                maximum: settings.values.maximum,
                types: settings.values.assessments
            )
            hasScanned = true
        } catch {
            message = error.localizedDescription
            hasScanned = true
        }
    }

    private func confirm() {
        let included = candidates.filter { $0.include }
        guard !included.isEmpty else { return }
        for candidate in included {
            guard let grade = settings.gradeValue(candidate.gradeText),
                  (settings.values.minimum...settings.values.maximum).contains(grade) else {
                message = settings.t("Correct the grades outside the selected scale before adding them.")
                return
            }
            guard let coefficient = GradeInput.number(candidate.coefficientText), coefficient > 0 else {
                message = settings.t("Every coefficient must be greater than 0.")
                return
            }
        }
        onImport(included)
        candidates = []
        hasScanned = false
        pickerItem = nil
    }
}
