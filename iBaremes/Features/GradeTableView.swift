import SwiftUI

/// The core of iBaremes: type the total points of a test and read the whole
/// points-to-grade table for the selected scale, in whole or half points.
struct GradeTableView: View {
    @ObservedObject var settings: AppSettings

    @State private var totalText = "20"
    @State private var halfPoints = false
    @State private var copied = false
    @Environment(\.isWideLayout) private var isWide
    @Environment(\.isDuoLayout) private var isDuo

    private var preferences: AppPreferences { settings.values }
    private var method: GradingMethod { preferences.method }
    private var total: Double? {
        guard let value = GradeInput.number(totalText), value > 0 else { return nil }
        return value
    }
    private var step: Double { halfPoints ? 0.5 : 1 }

    var body: some View {
        ScrollView {
            Group {
                if isDuo {
                    HStack(alignment: .top, spacing: 18) {
                        VStack(alignment: .leading, spacing: 12) {
                            entryCard
                            if !method.convertsScores {
                                message(settings.t("The letters and custom scales have no points table. Pick another scale above."))
                            } else if rows.isEmpty {
                                message(settings.t("Type a number to see the whole table."))
                            } else {
                                thresholdLine
                            }
                        }
                        .frame(width: 330)

                        if method.convertsScores && !rows.isEmpty {
                            table(rows: rows)
                                .frame(maxWidth: .infinity, alignment: .leading)

                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 18) {
                        entryCard
                        if !method.convertsScores {
                            message(settings.t("The letters and custom scales have no points table. Pick another scale above."))
                        } else if rows.isEmpty {
                            message(settings.t("Type a number to see the whole table."))
                        } else {
                            thresholdLine
                            table(rows: rows)
                        }
                        PrivacyFootnote(text: settings.t("Everything is calculated and stored on this device."))
                    }
                }
            }
            .frame(maxWidth: isDuo ? .infinity : 760)

            .frame(maxWidth: .infinity)
            .padding(.horizontal, isDuo ? 16 : 24)
            .padding(.top, isDuo ? 6 : 12)
            .padding(.bottom, isDuo ? 16 : 96)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .appBackground()
        .navigationTitle(settings.t("Grade table"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(copied ? settings.t("Copied") : settings.t("Copy")) { copyTable() }
                    .font(.body.weight(.medium))
                    .disabled(rows.isEmpty)
            }
        }
    }

    // MARK: Entry

    private var entryCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(settings.t("Total points"))
                    .font(.body)
                    .foregroundStyle(Brand.ink)
                Spacer(minLength: 8)
                TextField("20", text: $totalText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(.body, weight: .semibold))
                    .monospacedDigit()
                    .frame(width: 92)
                    .field()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)

            Divider().overlay(Brand.hairline).padding(.leading, 16)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(settings.t("Half points"))
                        .font(.body)
                        .foregroundStyle(Brand.ink)
                    Text(settings.t("Count by 0.5 instead of 1."))
                        .font(.footnote)
                        .foregroundStyle(Brand.secondaryInk)
                }
                Spacer(minLength: 8)
                Toggle("", isOn: $halfPoints)
                    .labelsHidden()
                    .tint(Brand.accent)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)

            Divider().overlay(Brand.hairline).padding(.leading, 16)

            HStack(spacing: 12) {
                Text(settings.t("Scale"))
                    .font(.body)
                    .foregroundStyle(Brand.ink)
                Spacer(minLength: 8)
                Menu {
                    ForEach(GradingMethod.allCases) { candidate in
                        Button {
                            settings.apply(candidate)
                        } label: {
                            if candidate == method {
                                Label(settings.t(candidate.titleKey), systemImage: "checkmark")
                            } else {
                                Text(settings.t(candidate.titleKey))
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(settings.t(method.titleKey))
                            .font(.subheadline)
                            .foregroundStyle(Brand.accent)
                            .multilineTextAlignment(.trailing)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Brand.accent.opacity(0.7))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
        }
        .background(Brand.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Brand.hairline, lineWidth: 1)
        )
    }

    // MARK: Table

    private var rowHeight: CGFloat { isDuo ? 25 : (isWide ? 50 : 33) }

    private var thresholdLine: some View {
        Text(thresholdSentence)
            .font(.system(size: isDuo ? 12.5 : (isWide ? 17 : 14), weight: .semibold))
            .foregroundStyle(Brand.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 2)
    }

    private var thresholdSentence: String {
        guard let total, let passingPoints else {
            return settings.t("Pass mark: grade %@ from %@ points (%@ %%).", settings.compact(preferences.passing), "—", "—")
        }
        let percent = Int(((passingPoints / total) * 100).rounded())
        return settings.t(
            "Pass mark: grade %@ from %@ points (%@ %%).",
            settings.compact(preferences.passing),
            settings.compact(passingPoints),
            String(percent)
        )
    }

    private func table(rows: [Row]) -> some View {
        VStack(spacing: 0) {
            headerRow
            ForEach(Array(rows.enumerated()), id: \.element.points) { index, row in
                dataRow(row, striped: !index.isMultiple(of: 2))
            }
        }
        .background(Brand.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Brand.hairline, lineWidth: 1)
        )
    }

    private var headerRow: some View {
        HStack(spacing: 0) {
            Text(settings.t("Points")).frame(maxWidth: .infinity)
            Text(settings.t("Grade")).frame(maxWidth: .infinity)
            Text(settings.t("Percent")).frame(maxWidth: .infinity)
        }
        .font(.system(size: isDuo ? 10.5 : (isWide ? 15 : 11.5), weight: .semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .foregroundStyle(.white)
        .frame(height: rowHeight)
        .background(Brand.blueDeep)
    }

    private func dataRow(_ row: Row, striped: Bool) -> some View {
        HStack(spacing: 0) {
            Text(settings.compact(row.points))
                .font(.system(size: isDuo ? 12 : (isWide ? 17 : 13), weight: .semibold))
                .foregroundStyle(Brand.ink)
                .frame(maxWidth: .infinity)
            HStack(spacing: isDuo ? 3 : (isWide ? 8 : 4)) {
                gradeMark(row.grade)
                    .font(.system(size: isDuo ? 14 : (isWide ? 21 : 14.5), weight: .semibold))
                    .foregroundStyle(Brand.ink)
                Text("(\(exactText(row.exact)))")
                    .font(.system(size: isDuo ? 9.5 : (isWide ? 14 : 10.5)))
                    .foregroundStyle(Brand.muted)
            }
            .frame(maxWidth: .infinity)
            Text("\(row.percent)%")
                .font(.system(size: isDuo ? 11 : (isWide ? 16 : 12.5), weight: .medium))
                .foregroundStyle(Brand.ink)
                .frame(maxWidth: .infinity)
        }
        .monospacedDigit()
        .frame(height: rowHeight)
        .background(striped ? Brand.paperAlt : Brand.surface)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Brand.hairline).frame(height: 0.5)
        }
    }

    /// Grade as a teacher writes it: whole numbers, then the half glyph.
    private func gradeMark(_ value: Double) -> Text {
        let whole = floor(value)
        let fraction = value - whole
        if method != .percentage && abs(fraction - 0.5) < 0.001 {
            return Text("\(Int(whole))")
                + Text("½").font(.system(size: isWide ? 15 : 12, weight: .semibold)).baselineOffset(isWide ? 7 : 5)
        }
        return Text(settings.compact(value))
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Brand.secondaryInk)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 18, radius: 18)
    }

    // MARK: Maths

    private struct Row {
        var points: Double
        var grade: Double
        var exact: Double
        var percent: Int
    }

    private var rows: [Row] {
        guard let total, method.convertsScores else { return [] }
        var points: [Double] = []
        var value = total
        while value > 0.0001 {
            points.append(value)
            value -= step
        }
        points.append(0)
        return points.map { point in
            let ratio = point / total
            let grade = settings.grade(forRatio: ratio) ?? 0
            let exact = method.grade(
                ratio: ratio,
                threshold: preferences.threshold,
                anchors: (preferences.anchorOne, preferences.anchorFour, preferences.anchorSix)
            ) ?? grade
            return Row(points: point, grade: grade, exact: exact, percent: Int((ratio * 100).rounded()))
        }
    }

    /// Lowest score that still gives the passing grade, read off the table itself.
    private var passingPoints: Double? {
        rows.reversed().first { $0.grade >= preferences.passing - 0.0001 }?.points
    }

    /// Two decimals for the exact value shown in brackets.
    private func exactText(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = settings.locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        if preferences.decimal == .comma { formatter.decimalSeparator = "," }
        if preferences.decimal == .dot { formatter.decimalSeparator = "." }
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    private func gradeText(_ value: Double) -> String {
        if method == .percentage { return settings.compact(value) }
        let formatter = NumberFormatter()
        formatter.locale = settings.locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = max(1, preferences.precision)
        if preferences.decimal == .comma { formatter.decimalSeparator = "," }
        if preferences.decimal == .dot { formatter.decimalSeparator = "." }
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    private func copyTable() {
        guard let total else { return }
        var lines = ["\(settings.t("Grade table")) · \(settings.compact(total)) \(settings.t("Points"))"]
        lines.append("\(settings.t("Points"))\t\(settings.t("Grade"))\t\(settings.t("Percent"))")
        for row in rows {
            lines.append("\(settings.compact(row.points))\t\(gradeText(row.grade))\t\(row.percent)%")
        }
        UIPasteboard.general.string = lines.joined(separator: "\n")
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.easeInOut(duration: 0.2)) { copied = true }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            withAnimation(.easeInOut(duration: 0.2)) { copied = false }
        }
    }
}
