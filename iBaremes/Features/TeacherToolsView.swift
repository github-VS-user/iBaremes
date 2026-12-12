import SwiftUI
import Charts

struct WeightedValue: Identifiable, Equatable {
    var id = UUID()
    var value: Double
    var weight: Double
}

enum TeacherCalculator {
    static func weighted(_ values: [WeightedValue]) -> Double? {
        let usable = values.filter { $0.value.isFinite && $0.weight.isFinite && $0.weight > 0 }
        guard !usable.isEmpty else { return nil }
        let weight = usable.reduce(0) { $0 + $1.weight }
        guard weight > 0 else { return nil }
        return usable.reduce(0) { $0 + $1.value * $1.weight } / weight
    }

    static func blended(current: Double?, currentWeight: Double, scenarioGrade: Double, scenarioWeight: Double) -> Double? {
        guard scenarioWeight > 0 else { return nil }
        let weight = max(0, currentWeight)
        guard let current else { return scenarioGrade }
        return (current * weight + scenarioGrade * scenarioWeight) / (weight + scenarioWeight)
    }
}

private struct ClassRow: Identifiable {
    var id = UUID()
    var label = ""
    var grade = ""
    var count = ""
}

private struct GroupChartItem: Identifiable {
    let id = UUID()
    let label: String
    let average: Double
}

struct TeacherToolsView: View {
    @ObservedObject var settings: AppSettings

    private enum Mode: String, CaseIterable, Identifiable {
        case classAverage, scenario, periods
        var id: Self { self }
        var title: String {
            switch self {
            case .classAverage: return "Class"
            case .scenario: return "What if"
            case .periods: return "Year"
            }
        }
    }

    @State private var mode: Mode = .classAverage
    @State private var rows: [ClassRow] = [ClassRow(label: "")]
    @State private var currentAverage = ""
    @State private var currentWeight = ""
    @State private var firstScenario = ""
    @State private var secondScenario = ""
    @State private var scenarioWeight = ""
    @State private var firstPeriod = ""
    @State private var firstPeriodWeight = "1"
    @State private var secondPeriod = ""
    @State private var secondPeriodWeight = "1"

    private var preferences: AppPreferences { settings.values }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(settings.t("Weighting, scenarios and period averages. No student records."))
                    .font(.subheadline)
                    .foregroundStyle(Brand.secondaryInk)

                Picker("Tool", selection: $mode) {
                    ForEach(Mode.allCases) { Text(settings.t($0.title)).tag($0) }
                }
                .pickerStyle(.segmented)

                switch mode {
                case .classAverage: classAverageSection
                case .scenario: scenarioSection
                case .periods: periodsSection
                }
            }
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .appBackground()
        .navigationTitle(settings.t("Class tools"))
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Class average

    private var classAverageSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(settings.t("Enter each group average and the number of students."))
                .font(.subheadline)
                .foregroundStyle(Brand.secondaryInk)

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Text(settings.t("Group name")).frame(maxWidth: .infinity, alignment: .leading)
                    Text(settings.t("Average")).frame(width: 78)
                    Text(settings.t("Students")).frame(width: 66)
                    Text("").frame(width: 22)
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Brand.muted)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                Divider().overlay(Brand.hairline)

                ForEach($rows) { $row in
                    groupRow($row)
                    Divider().overlay(Brand.hairline).padding(.leading, 16)
                }

                Button {
                    rows.append(ClassRow(label: ""))
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "plus").font(.system(size: 12, weight: .semibold))
                        Text(settings.t("Add group"))
                        Spacer()
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Brand.accent)
                    .padding(.horizontal, 16)
                    .frame(height: 46)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .background(Brand.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Brand.hairline, lineWidth: 1)
            )

            if !issues.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(issues, id: \.self) { issue in
                        Text(issue)
                            .font(.footnote)
                            .foregroundStyle(Brand.danger)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if let average = classAverage {
                classSummary(average)
                if !chartItems.isEmpty { chartCard }
            }
        }
    }

    private func groupRow(_ row: Binding<ClassRow>) -> some View {
        HStack(spacing: 10) {
            TextField(settings.t("Group name"), text: row.label)
                .font(.system(size: 15, weight: .medium))
                .frame(maxWidth: .infinity)
                .accessibilityLabel(settings.t("Group name"))

            TextField("—", text: row.grade)
                .font(.system(size: 15, weight: .medium))
                .multilineTextAlignment(.center)
                .keyboardType(.decimalPad)
                .frame(width: 78)
                .field()
                .accessibilityLabel(settings.t("Group average"))

            TextField("—", text: row.count)
                .font(.system(size: 15, weight: .medium))
                .multilineTextAlignment(.center)
                .keyboardType(.numberPad)
                .frame(width: 66)
                .field()
                .accessibilityLabel(settings.t("Students"))

            Button {
                rows.removeAll { $0.id == row.wrappedValue.id }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Brand.muted)
            }
            .buttonStyle(.plain)
            .frame(width: 22)
            .disabled(rows.count == 1)
            .opacity(rows.count == 1 ? 0.3 : 1)
            .accessibilityLabel(settings.t("Remove group"))
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
    }

    private var issues: [String] {
        var found: [String] = []
        for (index, row) in rows.enumerated() {
            let name = row.label.trimmingCharacters(in: .whitespacesAndNewlines)
            let label = name.isEmpty ? settings.t("Group %d", index + 1) : name
            if !row.grade.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                if let grade = settings.gradeValue(row.grade) {
                    if !(preferences.minimum...preferences.maximum).contains(grade) {
                        found.append(settings.t("%@: average outside the scale.", label))
                    }
                } else {
                    found.append(settings.t("%@: enter a number.", label))
                }
            }
            if !row.count.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               (GradeInput.number(row.count) ?? 0) <= 0 {
                found.append(settings.t("%@: students must be above 0.", label))
            }
        }
        return found
    }

    private func classSummary(_ average: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(settings.t("Class average"))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Brand.secondaryInk)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(settings.formatted(average))
                    .font(.system(size: 40, weight: .semibold))
                    .tracking(-1.2)
                    .monospacedDigit()
                    .foregroundStyle(Brand.ink)
                Text("/ \(settings.inputString(preferences.maximum))")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Brand.secondaryInk)
            }
            Text(settings.t("%d students in %d groups", Int(studentCount), validRows.count))
                .font(.footnote)
                .foregroundStyle(Brand.secondaryInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 18, radius: 18)
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(settings.t("Average by group"))
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Brand.ink)
            Chart(chartItems) { item in
                BarMark(
                    x: .value("Group", item.label),
                    y: .value(settings.t("Average"), item.average)
                )
                .foregroundStyle(Brand.blue)
                .cornerRadius(6)
            }
            .chartYScale(domain: preferences.minimum...preferences.maximum)
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel().font(.caption2).foregroundStyle(Brand.secondaryInk)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine().foregroundStyle(Brand.hairline)
                    AxisValueLabel().font(.caption2).foregroundStyle(Brand.secondaryInk)
                }
            }
            .frame(height: 190)
        }
        .card(padding: 18, radius: 18)
    }

    private var validRows: [(grade: Double, count: Double)] {
        rows.compactMap { row in
            guard let grade = settings.gradeValue(row.grade),
                  (preferences.minimum...preferences.maximum).contains(grade),
                  let count = GradeInput.number(row.count), count > 0 else { return nil }
            return (grade, count)
        }
    }

    private var studentCount: Double { validRows.reduce(0) { $0 + $1.count } }

    private var classAverage: Double? {
        TeacherCalculator.weighted(validRows.map { WeightedValue(value: $0.grade, weight: $0.count) })
    }

    private var chartItems: [GroupChartItem] {
        rows.enumerated().compactMap { index, row in
            guard let grade = settings.gradeValue(row.grade),
                  (preferences.minimum...preferences.maximum).contains(grade),
                  let count = GradeInput.number(row.count), count > 0 else { return nil }
            let name = row.label.trimmingCharacters(in: .whitespacesAndNewlines)
            return GroupChartItem(label: name.isEmpty ? settings.t("Group %d", index + 1) : name, average: grade)
        }
    }

    // MARK: What if

    private var scenarioSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(settings.t("Compare two grades for the same upcoming assessment."))
                .font(.subheadline)
                .foregroundStyle(Brand.secondaryInk)

            VStack(spacing: 14) {
                numberRow(settings.t("Current average"), text: $currentAverage, optional: true)
                Divider().overlay(Brand.hairline)
                numberRow(settings.t("Current coefficient"), text: $currentWeight)
                Divider().overlay(Brand.hairline)
                numberRow(settings.t("Assessment coefficient"), text: $scenarioWeight)
            }
            .card()

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: settings.t("Grade A"))
                    TextField("0.0", text: $firstScenario)
                        .font(.system(.body, weight: .semibold))
                        .keyboardType(.decimalPad)
                        .field()
                }
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: settings.t("Grade B"))
                    TextField("0.0", text: $secondScenario)
                        .font(.system(.body, weight: .semibold))
                        .keyboardType(.decimalPad)
                        .field()
                }
            }

            if let a = scenarioResult(firstScenario), let b = scenarioResult(secondScenario) {
                HStack(spacing: 12) {
                    ResultPanel(title: settings.t("With A"), value: settings.formatted(a), detail: firstScenario, valueColor: a > b ? Brand.positive : Brand.ink)
                    ResultPanel(title: settings.t("With B"), value: settings.formatted(b), detail: secondScenario, valueColor: b > a ? Brand.positive : Brand.ink)
                }
                Text(b > a ? settings.t("Grade B gives the higher average.") : b < a ? settings.t("Grade A gives the higher average.") : settings.t("Both grades give the same average."))
                    .font(.subheadline)
                    .foregroundStyle(Brand.secondaryInk)
            } else {
                Text(settings.t("Enter both grades and a positive assessment coefficient."))
                    .font(.subheadline)
                    .foregroundStyle(Brand.secondaryInk)
            }
        }
    }

    private func numberRow(_ label: String, text: Binding<String>, optional: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Brand.secondaryInk)
            Spacer(minLength: 12)
            TextField(optional ? settings.t("Optional") : "0", text: text)
                .font(.system(.body, weight: .semibold))
                .multilineTextAlignment(.trailing)
                .keyboardType(.decimalPad)
                .field()
                .frame(width: 120)
        }
    }

    private func scenarioResult(_ text: String) -> Double? {
        guard let grade = settings.gradeValue(text),
              (preferences.minimum...preferences.maximum).contains(grade),
              let weight = GradeInput.number(scenarioWeight), weight > 0 else { return nil }
        let current = settings.gradeValue(currentAverage)
        let weightNow = GradeInput.number(currentWeight) ?? 0
        if current == nil {
            return TeacherCalculator.blended(current: nil, currentWeight: 0, scenarioGrade: grade, scenarioWeight: weight)
        }
        guard let current, weightNow >= 0 else { return nil }
        return TeacherCalculator.blended(current: current, currentWeight: weightNow, scenarioGrade: grade, scenarioWeight: weight)
    }

    // MARK: Periods

    private var periodsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(settings.t("Combine period results with their own weights."))
                .font(.subheadline)
                .foregroundStyle(Brand.secondaryInk)

            periodCard(title: settings.t("First period"), grade: $firstPeriod, weight: $firstPeriodWeight)
            periodCard(title: settings.t("Second period"), grade: $secondPeriod, weight: $secondPeriodWeight)

            if let combined = combinedPeriods {
                ResultPanel(title: settings.t("Year average"), value: settings.formatted(combined), detail: settings.t("Weighted across both periods"))
            } else {
                Text(settings.t("Enter both period averages and their weights."))
                    .font(.subheadline)
                    .foregroundStyle(Brand.secondaryInk)
            }
        }
    }

    private func periodCard(title: String, grade: Binding<String>, weight: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(Brand.ink)
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: settings.t("Average"))
                    TextField("0.0", text: grade)
                        .font(.system(.body, weight: .semibold))
                        .keyboardType(.decimalPad)
                        .field()
                        .accessibilityLabel("\(title), \(settings.t("Average"))")
                }
                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: settings.t("Weight"))
                    TextField("1", text: weight)
                        .font(.system(.body, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .keyboardType(.decimalPad)
                        .field()
                        .frame(width: 96)
                        .accessibilityLabel("\(title), \(settings.t("Weight"))")
                }
            }
        }
        .card()
    }

    private var combinedPeriods: Double? {
        var values: [WeightedValue] = []
        if let a = settings.gradeValue(firstPeriod), let w = GradeInput.number(firstPeriodWeight), w > 0 {
            values.append(WeightedValue(value: a, weight: w))
        }
        if let b = settings.gradeValue(secondPeriod), let w = GradeInput.number(secondPeriodWeight), w > 0 {
            values.append(WeightedValue(value: b, weight: w))
        }
        return TeacherCalculator.weighted(values)
    }
}
