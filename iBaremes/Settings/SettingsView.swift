import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    var onClearHistory: () -> Void
    var onResetAll: () -> Void

    @State private var draft = AppPreferences()
    @State private var loaded = false
    @State private var problem: String?
    @State private var confirmClearHistory = false
    @State private var confirmReset = false
    @State private var showFeedback = false
    @State private var samplePoints = "15"
    @State private var sampleTotal = "20"

    private var isDirty: Bool { draft != settings.values }

    var body: some View {
        Form {
            roleSection
            gradingSection
            assessmentSection
            if draft.scale == .letters { lettersSection }
            appearanceSection
            converterSection
            historySection
            dataSection
        }
        .tint(Brand.accent)
        .scrollContentBackground(.hidden)
        .frame(maxWidth: 780)
        .frame(maxWidth: .infinity)
        .appBackground()
        .navigationTitle(settings.t("Settings"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(settings.t("Save")) { save() }
                    .font(.body.weight(.semibold))
                    .disabled(!isDirty)
            }
        }
        .onAppear {
            if !loaded { draft = settings.values; loaded = true }
        }
        .onChange(of: settings.values) { _, newValue in
            draft = newValue
            loaded = true
        }
        .alert(settings.t("Check these settings"), isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
            Button(settings.t("OK"), role: .cancel) { problem = nil }
        } message: { Text(problem ?? "") }
        .confirmationDialog(settings.t("Clear all saved calculations?"), isPresented: $confirmClearHistory, titleVisibility: .visible) {
            Button(settings.t("Clear history"), role: .destructive, action: onClearHistory)
            Button(settings.t("Cancel"), role: .cancel) { }
        }
        .sheet(isPresented: $showFeedback) {
            FeedbackView(settings: settings)
        }
        .confirmationDialog(settings.t("Reset every setting?"), isPresented: $confirmReset, titleVisibility: .visible) {
            Button(settings.t("Reset all settings"), role: .destructive, action: onResetAll)
            Button(settings.t("Cancel"), role: .cancel) { }
        } message: {
            Text(settings.t("This restores the default scale, coefficients and language. Saved history is cleared too, and the setup starts again."))
        }
    }

    private var roleSection: some View {
        Section {
            Picker(settings.t("I am a"), selection: $draft.role) {
                ForEach(AppRole.allCases) { Text(settings.title(for: $0)).tag($0) }
            }
            .pickerStyle(.segmented)
            Text(draft.role == .teacher
                 ? settings.t("Teacher mode adds class tools and keeps the same local storage.")
                 : settings.t("Student mode focuses on your own average and target."))
                .font(.footnote)
                .foregroundStyle(Brand.secondaryInk)
        } header: {
            sectionHeader(settings.t("Role"))
        }
    }

    private var gradingSection: some View {
        Section {
            Picker(settings.t("Barème"), selection: $draft.method) {
                ForEach(GradingMethod.allCases) { method in
                    Text(settings.t(method.titleKey)).tag(method)
                }
            }
            .onChange(of: draft.method) { _, method in
                applyScale(for: method)
            }
            Text(settings.t(draft.method.detailKey))
                .font(.footnote)
                .foregroundStyle(Brand.secondaryInk)
            if draft.method.usesThreshold { thresholdEditor }
            Picker(settings.t("Scale"), selection: $draft.scale) {
                ForEach(GradeScaleKind.allCases) { Text(settings.title(for: $0)).tag($0) }
            }
            .pickerStyle(.segmented)
            LabeledContent(settings.t("Minimum")) {
                TextField("1", value: $draft.minimum, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
            LabeledContent(settings.t("Maximum")) {
                TextField("6", value: $draft.maximum, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
            LabeledContent(settings.t("Passing from")) {
                TextField("4", value: $draft.passing, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
            Stepper(settings.t("Decimals: %d", draft.precision), value: $draft.precision, in: 0...4)
            Picker(settings.t("Rounding"), selection: $draft.rounding) {
                ForEach(GradeRounding.allCases) { Text(settings.title(for: $0)).tag($0) }
            }
            Picker(settings.t("Round to"), selection: $draft.roundingIncrement) {
                Text(settings.t("Displayed decimals")).tag(0.0)
                Text("0.1").tag(0.1)
                Text("0.25").tag(0.25)
                Text("0.5").tag(0.5)
                Text("1").tag(1.0)
            }
        } header: {
            sectionHeader(settings.t("Grading"))
        } footer: {
            if let reason = validationReason {
                Text(reason).foregroundStyle(Brand.danger)
            } else {
                Text(settings.t("Results are rounded only when they are shown."))
            }
        }
    }

    private var thresholdEditor: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(settings.t("Pass mark")).font(.subheadline)
                Spacer()
                Text("\(Int((draft.threshold * 100).rounded()))%")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Brand.secondaryInk)
            }
            Slider(value: $draft.threshold, in: 0.5...0.9, step: 0.05)
                .tint(Brand.accent)
        }
    }

    private var assessmentSection: some View {
        Section {
            Toggle(settings.t("Use coefficients"), isOn: $draft.useCoefficients)
            ForEach($draft.assessments) { $kind in
                HStack {
                    TextField(settings.t("Name"), text: $kind.name)
                    TextField(settings.t("Coefficient"), value: $kind.coefficient, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 72)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(kind.name), \(settings.t("Coefficient")) \(kind.coefficient)")
            }
            .onDelete { draft.assessments.remove(atOffsets: $0) }
            Button {
                draft.assessments.append(AssessmentKind(name: "Quiz", coefficient: 1))
            } label: {
                Label(settings.t("Add assessment type"), systemImage: "plus")
            }
        } header: {
            sectionHeader(settings.t("Assessment types"))
        } footer: {
            Text(settings.t("These names and default coefficients appear in both calculators."))
        }
    }

    private var lettersSection: some View {
        Section {
            ForEach($draft.letters) { $mark in
                HStack {
                    TextField(settings.t("Letter"), text: $mark.label)
                        .frame(width: 64)
                    TextField(settings.t("Value"), value: $mark.value, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
            }
            .onDelete { draft.letters.remove(atOffsets: $0) }
            Button {
                draft.letters.append(LetterMark(label: "A", value: draft.maximum))
            } label: {
                Label(settings.t("Add letter"), systemImage: "plus")
            }
        } header: {
            sectionHeader(settings.t("Letter values"))
        }
    }

    private var appearanceSection: some View {
        Section {
            Picker(settings.t("Theme"), selection: $draft.theme) {
                ForEach(AppTheme.allCases) { Text(settings.title(for: $0)).tag($0) }
            }
            Picker(settings.t("Language"), selection: $draft.language) {
                ForEach(AppLanguage.allCases) { Text(settings.title(for: $0)).tag($0) }
            }
            Picker(settings.t("Decimal separator"), selection: $draft.decimal) {
                ForEach(DecimalPreference.allCases) { Text(settings.title(for: $0)).tag($0) }
            }
            Picker(settings.t("Date format"), selection: $draft.date) {
                ForEach(DatePreference.allCases) { Text(settings.title(for: $0)).tag($0) }
            }
        } header: {
            sectionHeader(settings.t("Appearance and format"))
        }
    }

    private var converterSection: some View {
        Section {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    FieldLabel(text: settings.t("Points"))
                    TextField("15", text: $samplePoints)
                        .keyboardType(.decimalPad)
                        .field()
                }
                VStack(alignment: .leading, spacing: 4) {
                    FieldLabel(text: settings.t("Out of"))
                    TextField("20", text: $sampleTotal)
                        .keyboardType(.decimalPad)
                        .field()
                }
            }
            HStack {
                Text(settings.t("Try a score"))
                    .font(.subheadline)
                    .foregroundStyle(Brand.secondaryInk)
                Spacer()
                Text(sampleGrade)
                    .font(.system(.title3, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Brand.ink)
            }
        } header: {
            sectionHeader(settings.t("Barème"))
        } footer: {
            Text(settings.t(draft.method.detailKey))
        }
    }

    private var historySection: some View {
        Section {
            Toggle(settings.t("Save calculations on this device"), isOn: $draft.historyEnabled)
            Button(role: .destructive) { confirmClearHistory = true } label: {
                Label(settings.t("Clear history"), systemImage: "trash")
            }
        } header: {
            sectionHeader(settings.t("History"))
        }
    }

    private var dataSection: some View {
        Section {
            Button { showFeedback = true } label: {
                Label(settings.t("Feedback"), systemImage: "bubble.left")
            }
            Button(role: .destructive) { confirmReset = true } label: {
                Label(settings.t("Reset all settings"), systemImage: "arrow.counterclockwise")
            }
            Link(settings.t("Help and support"), destination: URL(string: "https://ibaremes.ch/")!)
        } header: {
            sectionHeader(settings.t("Data"))
        } footer: {
            Text(settings.t("Everything is stored on this device. There is no account and no server."))
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Brand.secondaryInk)
            .textCase(nil)
    }

    private var sampleGrade: String {
        guard draft.method.convertsScores,
              let points = GradeInput.number(samplePoints),
              let total = GradeInput.number(sampleTotal), total > 0 else { return "—" }
        guard let grade = draft.method.rounded(ratio: points / total, threshold: draft.threshold,
                                               anchors: (draft.anchorOne, draft.anchorFour, draft.anchorSix)) else { return "—" }
        return NumberFormatter.localizedString(from: NSNumber(value: grade), number: .decimal)
    }

    private func applyScale(for method: GradingMethod) {
        let scale = method.scale
        draft.minimum = scale.minimum
        draft.maximum = scale.maximum
        draft.passing = scale.passing
        draft.scale = method == .letters ? .letters : .numeric
        draft.precision = method == .france20 ? 1 : 2
    }

    private var validationReason: String? {
        guard draft.minimum.isFinite, draft.maximum.isFinite, draft.passing.isFinite else { return settings.t("Enter valid numbers.") }
        if draft.minimum >= draft.maximum { return settings.t("The minimum must be lower than the maximum.") }
        if !(draft.minimum...draft.maximum).contains(draft.passing) { return settings.t("The passing grade must sit inside the scale.") }
        if draft.assessments.isEmpty { return settings.t("Keep at least one assessment type.") }
        if draft.assessments.contains(where: { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { return settings.t("Every assessment type needs a name.") }
        if draft.assessments.contains(where: { !($0.coefficient > 0) }) { return settings.t("Every coefficient must be greater than 0.") }
        let names = draft.assessments.map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        if Set(names).count != names.count { return settings.t("Assessment names must be different.") }
        return nil
    }

    private func save() {
        if draft.language != settings.values.language {
            let previousDefaults = Set(AppPreferences.defaultAssessmentNames(for: settings.values.language))
            if Set(draft.assessments.map(\.name)) == previousDefaults {
                let names = AppPreferences.defaultAssessmentNames(for: draft.language)
                if names.count == draft.assessments.count {
                    for index in draft.assessments.indices {
                        draft.assessments[index].name = names[index]
                    }
                }
            }
        }
        guard draft.isValid else {
            problem = validationReason ?? settings.t("Some values are not valid.")
            return
        }
        settings.values = draft
    }
}

struct OnboardingView: View {
    @ObservedObject var settings: AppSettings
    var onFinish: () -> Void

    @State private var step = 0
    @State private var draft = AppPreferences()
    @State private var appeared = false

    private let languages: [AppLanguage] = [.fr, .de, .gsw, .en]

    var body: some View {
        ZStack {
            Brand.blueDeep.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 24)
                    .padding(.top, 18)

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        if step == 0 {
                            OnboardingMark(size: 84)
                                .frame(maxWidth: .infinity)
                                .opacity(appeared ? 1 : 0)
                                .scaleEffect(appeared ? 1 : 0.94)
                        }
                        Group {
                            switch step {
                            case 0: languageStep
                            case 1: roleStep
                            case 2: gradingStep
                            default: summaryStep
                            }
                        }
                        .id(step)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .offset(y: 16)),
                            removal: .opacity
                        ))
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 10)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)

                footer
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 20)
                    .background(Brand.blueDeep)
            }
            .frame(maxWidth: 640)
        }
        .onAppear {
            draft = settings.values
            #if DEBUG
            if let raw = ProcessInfo.processInfo.environment["IBAREMES_STEP"], let value = Int(raw), (0...3).contains(value) {
                step = value
            }
            #endif
            withAnimation(.easeOut(duration: 0.5)) { appeared = true }
            #if DEBUG
            startTour()
            #endif
        }
    }

    #if DEBUG
    private func startTour() {
        guard ProcessInfo.processInfo.environment["IBAREMES_TOUR"] == "1" else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            withAnimation(.easeInOut(duration: 0.25)) { step = 1 }
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            withAnimation(.easeInOut(duration: 0.25)) { step = 2 }
            try? await Task.sleep(nanoseconds: 2_300_000_000)
            withAnimation(.easeInOut(duration: 0.2)) { apply(.geneva) }
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            withAnimation(.easeInOut(duration: 0.2)) { apply(.federal) }
            try? await Task.sleep(nanoseconds: 1_900_000_000)
            withAnimation(.easeInOut(duration: 0.25)) { step = 3 }
            try? await Task.sleep(nanoseconds: 2_900_000_000)
            finish()
        }
    }
    #endif

    private var header: some View {
        HStack(spacing: 10) {
            Image("BrandMark")
                .resizable()
                .frame(width: 30, height: 30)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            Text("iBaremes")
                .font(.system(size: 18, weight: .semibold))
                .tracking(-0.3)
                .foregroundStyle(.white)
            Spacer()
            Button(settings.t("Skip")) { finish() }
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : -8)
    }

    private var footer: some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { index in
                    Capsule()
                        .fill(index == step ? Color.white : Color.white.opacity(0.3))
                        .frame(width: index == step ? 22 : 8, height: 4)
                }
                Spacer()
            }

            Button {
                if step < 3 {
                    withAnimation(.easeInOut(duration: 0.25)) { step += 1 }
                } else {
                    finish()
                }
            } label: {
                Text(step == 3 ? settings.t("Start using iBaremes") : settings.t("Continue"))
                    .font(.system(.headline, weight: .semibold))
                    .foregroundStyle(Brand.blueDeep)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)

            if step > 0 {
                Button(settings.t("Back")) {
                    withAnimation(.easeInOut(duration: 0.25)) { step -= 1 }
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white.opacity(0.7))
                .frame(maxWidth: .infinity)
            }
        }
        .opacity(appeared ? 1 : 0)
    }

    private var languageStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(settings.t("Language"))
                .font(.system(size: 32, weight: .semibold)).tracking(-0.8)
                .tracking(-0.8)
                .foregroundStyle(.white)
            Text(settings.t("Choose the language of the app"))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.72))
                .padding(.bottom, 2)

            ForEach(languages) { language in
                languageRow(language)
            }
        }
    }

    private func languageRow(_ language: AppLanguage) -> some View {
        let selected = settings.language == language
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                settings.values.language = language
                draft.language = language
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(nativeName(language))
                        .font(.system(.headline, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(languageExample(language))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.white : Color.white.opacity(0.4))
            }
            .padding(16)
            .background(
                Color.white.opacity(selected ? 0.18 : 0.08),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(selected ? 0.5 : 0.16), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func nativeName(_ language: AppLanguage) -> String {
        switch language {
        case .fr: return "Français"
        case .de: return "Deutsch"
        case .gsw: return "Schweizerdeutsch"
        case .en: return "English"
        case .system: return "System"
        }
    }

    private func languageExample(_ language: AppLanguage) -> String {
        switch language {
        case .fr: return "Moyenne, note, bulletin"
        case .de: return "Durchschnitt, Note, Zeugnis"
        case .gsw: return "Durchschnitt, Note, Zeugnis"
        case .en: return "Average, grade, report"
        case .system: return ""
        }
    }

    private var roleStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(settings.t("Who is using iBaremes?"))
                .font(.system(size: 32, weight: .semibold)).tracking(-0.8)
                .tracking(-0.8)
                .foregroundStyle(.white)
            Text(settings.t("This only changes the tools you see first."))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.72))
                .padding(.bottom, 2)

            option(settings.t("Student"), settings.t("Your average, target and history"), selected: draft.role == .student) {
                draft.role = .student
            }
            option(settings.t("Teacher"), settings.t("Weighting and scenarios"), selected: draft.role == .teacher) {
                draft.role = .teacher
            }
        }
    }

    private var gradingStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(settings.t("How are you graded?"))
                .font(.system(size: 28, weight: .semibold)).tracking(-0.6)
                .tracking(-0.7)
                .foregroundStyle(.white)
            Text(settings.t("Every Swiss system and the barèmes from ibaremes.ch."))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.72))

            Text(settings.t("Swiss systems"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
                .padding(.top, 4)

            ForEach(GradingMethod.allCases.filter { $0.region == .switzerland }) { method in
                methodRow(method)
            }

            Text(settings.t("Other systems"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
                .padding(.top, 8)

            ForEach(GradingMethod.allCases.filter { $0.region == .other }) { method in
                methodRow(method)
            }

            if draft.method.usesThreshold {
                thresholdCard
            }
        }
    }

    private func methodRow(_ method: GradingMethod) -> some View {
        let selected = draft.method == method
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                apply(method)
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Text(settings.t(method.titleKey))
                        .font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer(minLength: 8)
                    if let example = example(for: method) {
                        Text(example)
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.subheadline)
                        .foregroundStyle(selected ? Color.white : Color.white.opacity(0.35))
                }
                Text(settings.t(method.detailKey))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                Color.white.opacity(selected ? 0.18 : 0.07),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(selected ? 0.5 : 0.14), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func example(for method: GradingMethod) -> String? {
        guard method.convertsScores else {
            return method == .letters ? "A–F" : nil
        }
        guard let grade = method.rounded(ratio: 0.6, threshold: draft.threshold,
                                         anchors: (draft.anchorOne, draft.anchorFour, draft.anchorSix)) else { return nil }
        return settings.t("%d%% → %@", 60, settings.formatted(grade, precision: method == .percentage ? 0 : 1))
    }

    private var thresholdCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(settings.t("Pass mark"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(Int((draft.threshold * 100).rounded()))%")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.8))
            }
            Slider(value: $draft.threshold, in: 0.5...0.9, step: 0.05)
                .tint(.white)
            Text(settings.t("Linear above and below the pass mark"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(14)
        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
        )
    }

    private func apply(_ method: GradingMethod) {
        draft.method = method
        let scale = method.scale
        draft.minimum = scale.minimum
        draft.maximum = scale.maximum
        draft.passing = scale.passing
        draft.scale = method == .letters ? .letters : .numeric
        draft.precision = method == .france20 ? 1 : 2
    }

    private var summaryStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(settings.t("Ready"))
                .font(.system(size: 32, weight: .semibold)).tracking(-0.8)
                .tracking(-0.8)
                .foregroundStyle(.white)
            Text(draft.role == .teacher
                 ? settings.t("Teacher mode opens with class tools a tap away.")
                 : settings.t("Student mode opens with your average and target grade."))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.72))

            VStack(spacing: 12) {
                summaryRow(settings.t("Language"), nativeName(draft.language))
                Divider().overlay(Color.white.opacity(0.18))
                summaryRow(settings.t("Role"), settings.title(for: draft.role))
                Divider().overlay(Color.white.opacity(0.18))
                summaryRow(settings.t("Barème"), settings.t(draft.method.titleKey))
                Divider().overlay(Color.white.opacity(0.18))
                summaryRow(settings.t("Scale"), "\(draft.minimum.formatted())–\(draft.maximum.formatted()) · \(draft.passing.formatted())")
            }
            .padding(16)
            .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
            )
        }
    }

    private func summaryRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
            Spacer(minLength: 12)
            Text(value)
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.trailing)
        }
    }

    private func option(_ title: String, _ detail: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(.headline, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.white : Color.white.opacity(0.4))
            }
            .padding(16)
            .background(
                Color.white.opacity(selected ? 0.18 : 0.08),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(selected ? 0.5 : 0.16), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func finish() {
        if draft.isValid { settings.values = draft }
        onFinish()
    }
}
