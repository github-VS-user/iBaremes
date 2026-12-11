import Foundation
import Combine

// Kept as the built-in defaults; custom types are stored in AppPreferences.
enum AssessmentType: String, CaseIterable, Identifiable {
    case control, test, assessment, exam
    var id: Self { self }
    var title: String { switch self { case .control: return "Control"; case .test: return "Test"; case .assessment: return "Épreuve"; case .exam: return "Exam" } }
    var defaultCoefficient: String { switch self { case .control: return "1"; case .test: return "2"; case .assessment, .exam: return "3" } }
}

struct GradeRow: Identifiable, Codable, Equatable {
    var id = UUID()
    var assessmentID: UUID? = nil
    var grade = ""
    var coefficient = "1"
}

struct AverageSnapshot: Codable {
    var rows: [GradeRow]
    var preferences: AppPreferences
}

enum GradeInput {
    static func number(_ text: String) -> Double? {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard normalized.range(of: #"^-?\d+(?:\.\d+)?$"#, options: .regularExpression) != nil,
              let value = Double(normalized), value.isFinite else { return nil }
        return value
    }

    @MainActor static func error(for row: GradeRow, settings: AppSettings) -> String? {
        guard !row.grade.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let prefs = settings.values
        guard let grade = settings.gradeValue(row.grade), (prefs.minimum...prefs.maximum).contains(grade) else {
            return prefs.scale == .letters ? settings.t("Enter a valid letter or a grade within the selected scale.") : settings.t("Enter a grade within the selected scale.")
        }
        if prefs.useCoefficients {
            guard let coefficient = number(row.coefficient), coefficient > 0 else { return settings.t("Enter a coefficient greater than 0.") }
        }
        return nil
    }
}

@MainActor
final class CalculatorViewModel: ObservableObject {
    @Published var rows = [GradeRow()]
    func hasInvalidEntries(settings: AppSettings) -> Bool { rows.contains { GradeInput.error(for: $0, settings: settings) != nil } }
    func validEntries(settings: AppSettings) -> [WeightedGrade] {
        rows.compactMap { row in
            guard GradeInput.error(for: row, settings: settings) == nil, let grade = settings.gradeValue(row.grade) else { return nil }
            let weight = settings.values.useCoefficients ? GradeInput.number(row.coefficient) : 1
            guard let weight else { return nil }
            return WeightedGrade(grade: grade, coefficient: weight)
        }
    }
    func average(settings: AppSettings) -> Double? {
        guard !hasInvalidEntries(settings: settings) else { return nil }
        return GradeCalculator.weightedAverage(validEntries(settings: settings), gradeRange: settings.values.minimum...settings.values.maximum)
    }
    func addRow(settings: AppSettings) {
        let kind = settings.values.assessments.first
        rows.append(GradeRow(assessmentID: kind?.id, coefficient: settings.inputString(kind?.coefficient ?? 1)))
    }
    func removeRow(id: UUID) { rows.removeAll { $0.id == id }; if rows.isEmpty { rows = [GradeRow()] } }
    func reset() { rows = [GradeRow()] }
}
