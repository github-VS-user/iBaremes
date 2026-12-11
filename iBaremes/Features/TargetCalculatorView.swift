import SwiftUI

struct UpcomingAssessment: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = "Test"
    var coefficient = "2"
    var count = "1"
}

struct TargetSnapshot: Codable {
    var existing: [GradeRow]
    var upcoming: [UpcomingAssessment]
    var targetText: String
}

struct TargetCalculatorView: View {
    @ObservedObject var settings: AppSettings
    @Binding var restore: TargetSnapshot?
    var onSave: (TargetSnapshot, String) -> Void

    @State private var existing: [GradeRow] = [GradeRow()]
    @State private var upcoming: [UpcomingAssessment] = [UpcomingAssessment()]
    @State private var targetText = ""
    @Environment(\.isWideLayout) private var isWide

    private var preferences: AppPreferences { settings.values }
    private var range: ClosedRange<Double> { preferences.minimum...preferences.maximum }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                hero
                targetCard
                currentSection
                upcomingSection
                savePlanButton
                PrivacyFootnote(text: settings.t("Plans are calculated here and only stored if you save them."))
            }
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .appBackground()
        .navigationTitle(settings.t("Target"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: applyRestoreIfNeeded)
    }

    // MARK: Hero

    private var hero: some View {
        HeroPanel(tone: heroTone) {
            if let result = solved {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(heroCaption)
                                .font(.system(.subheadline, weight: .medium))
                                .foregroundStyle(.white.opacity(0.72))

                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(heroValue)
                                    .font(.system(size: 46, weight: .semibold)).tracking(-1.6)
                                    .monospacedDigit()
                                    .foregroundStyle(.white)
                                Text("/ \(settings.inputString(preferences.maximum))")
                                    .font(.system(.title3, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.65))
                            }

                            Text(heroDetail)
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.8))
                                .fixedSize(horizontal: false, vertical: true)

                            if let current = result.currentAverage {
                                GradeScaleStrip(
                                    fraction: fraction(for: current),
                                    passFraction: fraction(for: preferences.passing),
                                    minimumLabel: settings.inputString(preferences.minimum),
                                    maximumLabel: settings.inputString(preferences.maximum)
                                )
                                .padding(.top, 4)
                            }
                        }

                        Spacer(minLength: 0)
                    }

                    HStack(spacing: 18) {
                        heroStat(settings.t("Current"), result.currentAverage.map { settings.formatted($0) } ?? "—")
                        heroStat(settings.t("Future weight"), settings.compact(totalFutureWeight))
                        heroStat(settings.t("Best case"), settings.formatted(result.maximumAverage))
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(settings.t("Plan your target"))
                        .font(.system(size: 28, weight: .semibold)).tracking(-0.6)
                        .foregroundStyle(.white)
                    Text(validationMessage ?? settings.t("Enter a target to see the grade you need."))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.78))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func heroStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.6))
            Text(value)
                .font(.system(.subheadline, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
    }

    private var heroTone: Color {
        solved?.achievable == false ? Brand.danger : Brand.blue
    }

    private var heroCaption: String {
        guard let result = solved else { return settings.t("Your target") }
        if !result.achievable { return settings.t("Not reachable") }
        if result.alreadyReached { return settings.t("Target already reached") }
        return settings.t("You need on each assessment")
    }

    private var heroValue: String {
        guard let result = solved else { return "" }
        if !result.achievable {
            return settings.formatted(result.maximumAverage)
        }
        if result.alreadyReached {
            return settings.formatted(parsedTarget ?? 0)
        }
        return settings.formatted(result.requiredGrade ?? 0)
    }

    private var heroDetail: String {
        guard let result = solved else {
            return validationMessage ?? settings.t("Enter a target to see the grade you need.")
        }
        if !result.achievable {
            return settings.t("Even the maximum grade leaves you at %@.", settings.formatted(result.maximumAverage))
        }
        if result.alreadyReached {
            if let required = result.requiredGrade {
                return result.achievable
                    ? settings.t("Your average is above the target. A %@ keeps you there.", settings.formatted(required))
                    : settings.t("Your average is above the target.") + " " + settings.t("The upcoming weight is too large to keep it.")
            }
            return settings.t("Your current average is above the target.")
        }
        if let required = result.requiredGrade, required < preferences.minimum {
            return settings.t("Any grade keeps you above the target.")
        }
        return settings.t("On a scale of %@ to %@.", settings.inputString(preferences.minimum), settings.inputString(preferences.maximum))
    }

    private func fraction(for value: Double) -> Double {
        let span = preferences.maximum - preferences.minimum
        guard span > 0 else { return 0 }
        return (value - preferences.minimum) / span
    }

    // MARK: Target input

    @ViewBuilder private var savePlanButton: some View {
        if preferences.historyEnabled, let snapshot = validSnapshot, let result = solved {
            Button { onSave(snapshot, summary(for: result)) } label: {
                Label(settings.t("Save plan"), systemImage: "bookmark")
            }
            .buttonStyle(BrandButtonStyle())
        }
    }

    private var targetCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            FieldLabel(text: settings.t("Target average"))
            TextField("", text: $targetText)
                .font(.system(size: 28, weight: .bold))
                .monospacedDigit()
                .keyboardType(.decimalPad)
                .field()
                .accessibilityLabel(settings.t("Target average"))
            Text(settings.t("Scale %@–%@, passing from %@.", settings.inputString(preferences.minimum), settings.inputString(preferences.maximum), settings.inputString(preferences.passing)))
                .font(.caption)
                .foregroundStyle(Brand.secondaryInk)
        }
        .card()
    }

    // MARK: Sections

    private var currentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: settings.t("Current grades"), subtitle: settings.t("Leave empty if the year has not started."))
            VStack(spacing: 0) {
                ForEach($existing) { $row in
                    targetRow(row: $row, canDelete: existing.count > 1) {
                        existing.removeAll { $0.id == row.id }
                    }
                    if row.id != existing.last?.id {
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

            Button { existing.append(GradeRow()) } label: {
                Label(settings.t("Add current grade"), systemImage: "plus")
            }
            .buttonStyle(QuietButtonStyle())
        }
    }

    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: settings.t("Upcoming assessments"), subtitle: settings.t("Each one is assumed to receive the same grade."))
            VStack(spacing: 0) {
                ForEach($upcoming) { $item in
                    upcomingRow(item: $item, canDelete: upcoming.count > 1) {
                        upcoming.removeAll { $0.id == item.id }
                    }
                    if item.id != upcoming.last?.id {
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

            Button {
                upcoming.append(UpcomingAssessment(
                    name: preferences.assessments.first?.name ?? settings.t("Test"),
                    coefficient: settings.inputString(preferences.assessments.first?.coefficient ?? 2)
                ))
            } label: {
                Label(settings.t("Add upcoming assessment"), systemImage: "plus")
            }
            .buttonStyle(QuietButtonStyle())
        }
    }

    private func targetRow(row: Binding<GradeRow>, canDelete: Bool, remove: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Menu {
                    ForEach(preferences.assessments) { kind in
                        Button(kind.name) {
                            row.wrappedValue.assessmentID = kind.id
                            row.wrappedValue.coefficient = settings.inputString(kind.coefficient)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(preferences.assessments.first { $0.id == row.wrappedValue.assessmentID }?.name ?? settings.t("Custom"))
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

                Spacer()

                if canDelete {
                    Button(role: .destructive, action: remove) {
                        Image(systemName: "trash")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Brand.secondaryInk)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(settings.t("Remove current grade"))
                }
            }

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: settings.t("Grade"))
                    TextField("0.0", text: row.grade)
                        .font(.system(.body, weight: .semibold))
                        .keyboardType(preferences.scale == .letters ? .default : .decimalPad)
                        .field()
                        .accessibilityLabel(settings.t("Grade"))
                }
                if preferences.useCoefficients {
                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(text: settings.t("Coefficient"))
                        TextField("1", text: row.coefficient)
                            .font(.system(.body, weight: .semibold))
                            .multilineTextAlignment(.center)
                            .keyboardType(.decimalPad)
                            .field()
                            .frame(width: 108)
                            .accessibilityLabel(settings.t("Coefficient"))
                    }
                }
            }

            if let error = GradeInput.error(for: row.wrappedValue, settings: settings) {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(Brand.danger)
            }
        }
        .padding(16)
    }

    private func upcomingRow(item: Binding<UpcomingAssessment>, canDelete: Bool, remove: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                TextField(settings.t("Name"), text: item.name)
                    .font(.system(.body, weight: .semibold))
                    .field()
                    .accessibilityLabel(settings.t("Name"))
                if canDelete {
                    Button(role: .destructive, action: remove) {
                        Image(systemName: "trash")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Brand.secondaryInk)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(settings.t("Remove upcoming assessment"))
                }
            }

            HStack(spacing: 12) {
                if preferences.useCoefficients {
                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(text: settings.t("Coefficient"))
                        TextField("2", text: item.coefficient)
                            .font(.system(.body, weight: .semibold))
                            .multilineTextAlignment(.center)
                            .keyboardType(.decimalPad)
                            .field()
                            .accessibilityLabel(settings.t("Coefficient"))
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: settings.t("Count"))
                    TextField("1", text: item.count)
                        .font(.system(.body, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .keyboardType(.numberPad)
                        .field()
                        .frame(width: 88)
                        .accessibilityLabel(settings.t("Count"))
                }
            }
        }
        .padding(16)
    }

    // MARK: Logic

    private var parsedTarget: Double? { settings.gradeValue(targetText) }

    private var totalFutureWeight: Double {
        upcoming.compactMap { item -> Double? in
            guard let count = GradeInput.number(item.count), count >= 1, count.rounded() == count else { return nil }
            if preferences.useCoefficients {
                guard let coefficient = GradeInput.number(item.coefficient), coefficient > 0 else { return nil }
                return coefficient * count
            }
            return count
        }.reduce(0, +)
    }

    private var hasInvalidCurrent: Bool {
        existing.contains { GradeInput.error(for: $0, settings: settings) != nil }
    }

    private var validationMessage: String? {
        if targetText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return settings.t("Enter a target to see the grade you need.") }
        guard let target = parsedTarget else { return settings.t("Enter a valid target grade.") }
        guard range.contains(target) else { return settings.t("The target must be between %@ and %@.", settings.inputString(range.lowerBound), settings.inputString(range.upperBound)) }
        if hasInvalidCurrent { return settings.t("Fix the highlighted current grades first.") }
        for item in upcoming {
            if preferences.useCoefficients, (GradeInput.number(item.coefficient) ?? 0) <= 0 { return settings.t("Every upcoming coefficient must be greater than 0.") }
            guard let count = GradeInput.number(item.count), count >= 1, count.rounded() == count else { return settings.t("Each assessment count must be a whole number of at least 1.") }
        }
        if upcoming.isEmpty { return settings.t("Add at least one upcoming assessment.") }
        return nil
    }

    private var solved: TargetCalculator.Result? {
        guard validationMessage == nil, let target = parsedTarget else { return nil }
        let weights = upcomingWeights
        guard weights.count == upcoming.count else { return nil }
        return TargetCalculator.solve(current: currentEntries, futureWeights: weights, target: target, range: range)
    }

    private var currentEntries: [WeightedGrade] {
        existing.compactMap { row in
            guard GradeInput.error(for: row, settings: settings) == nil, let grade = settings.gradeValue(row.grade) else { return nil }
            let weight = preferences.useCoefficients ? GradeInput.number(row.coefficient) ?? 1 : 1
            return WeightedGrade(grade: grade, coefficient: weight)
        }
    }

    private var upcomingWeights: [Double] {
        upcoming.compactMap { item in
            guard let count = GradeInput.number(item.count), count >= 1, count.rounded() == count else { return nil }
            if preferences.useCoefficients {
                guard let coefficient = GradeInput.number(item.coefficient), coefficient > 0 else { return nil }
                return coefficient * count
            }
            return count
        }
    }

    private var validSnapshot: TargetSnapshot? {
        guard solved != nil else { return nil }
        return TargetSnapshot(existing: existing, upcoming: upcoming, targetText: targetText)
    }


    private func summary(for result: TargetCalculator.Result) -> String {
        if !result.achievable { return settings.t("Impossible target %@", settings.formatted(parsedTarget ?? 0)) }
        if let required = result.requiredGrade {
            return settings.t("Target %@ · need %@", settings.formatted(parsedTarget ?? 0), settings.formatted(required))
        }
        return settings.t("Target %@ already reached", settings.formatted(parsedTarget ?? 0))
    }

    private func applyRestoreIfNeeded() {
        if existing.count == 1, existing[0].assessmentID == nil, existing[0].grade.isEmpty,
           let first = preferences.assessments.first {
            existing[0].assessmentID = first.id
            existing[0].coefficient = settings.inputString(first.coefficient)
        }
        #if DEBUG
        if ProcessInfo.processInfo.environment["IBAREMES_DEMO"] == "1",
           targetText.isEmpty,
           existing.count == 1, existing[0].grade.isEmpty,
           let first = preferences.assessments.first {
            existing[0].assessmentID = first.id
            existing[0].grade = "4.5"
            existing[0].coefficient = settings.inputString(first.coefficient)
            upcoming = [UpcomingAssessment(name: preferences.assessments.dropFirst().first?.name ?? "Test", coefficient: "2", count: "1")]
            targetText = "5"
        }
        #endif
        guard let snapshot = restore else { return }
        existing = snapshot.existing.isEmpty ? [GradeRow()] : snapshot.existing
        upcoming = snapshot.upcoming.isEmpty ? [UpcomingAssessment()] : snapshot.upcoming
        targetText = snapshot.targetText
        restore = nil
    }
}
