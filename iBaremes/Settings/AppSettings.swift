import SwiftUI
import Combine

struct AssessmentKind: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var coefficient: Double
}

struct LetterMark: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var label: String
    var value: Double
}

enum AppRole: String, Codable, CaseIterable, Identifiable {
    case student, teacher
    var id: Self { self }
    var title: String { self == .student ? "Student" : "Teacher" }
}

enum AppTheme: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: Self { self }
    var title: String { rawValue.capitalized }
    var colorScheme: ColorScheme? {
        switch self { case .system: return nil; case .light: return .light; case .dark: return .dark }
    }
}

enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case system, en, fr, de, gsw
    var id: Self { self }
    var title: String {
        switch self {
        case .system: return "System"
        case .en: return "English"
        case .fr: return "French"
        case .de: return "German"
        case .gsw: return "Swiss German"
        }
    }
    var resolved: AppLanguage {
        guard self == .system else { return self }
        for identifier in Locale.preferredLanguages {
            let code = identifier.lowercased()
            if code.hasPrefix("fr") { return .fr }
            if code.hasPrefix("de-ch") || code.hasPrefix("gsw") { return .gsw }
            if code.hasPrefix("de") { return .de }
            if code.hasPrefix("en") { return .en }
        }
        return .en
    }
}

enum DecimalPreference: String, Codable, CaseIterable, Identifiable {
    case system, dot, comma
    var id: Self { self }
    var title: String { switch self { case .system: return "System"; case .dot: return "Dot (.)"; case .comma: return "Comma (,)" } }
}

enum DatePreference: String, Codable, CaseIterable, Identifiable {
    case system, short, long
    var id: Self { self }
    var title: String { rawValue.capitalized }
}

enum GradeScaleKind: String, Codable, CaseIterable, Identifiable {
    case numeric, letters
    var id: Self { self }
    var title: String { self == .numeric ? "Numeric" : "Letters" }
}

enum GradeRounding: String, Codable, CaseIterable, Identifiable {
    case nearest, up, down
    var id: Self { self }
    var title: String { switch self { case .nearest: return "Nearest"; case .up: return "Up"; case .down: return "Down" } }
}

struct AppPreferences: Codable, Equatable {
    static func defaultAssessmentNames(for language: AppLanguage) -> [String] {
        switch language.resolved {
        case .fr: return ["Contrôle", "Test", "Épreuve", "Examen"]
        case .de: return ["Kontrolle", "Test", "Prüfung", "Examen"]
        case .gsw: return ["Kontrolle", "Test", "Prüefig", "Examen"]
        default: return ["Control", "Test", "Épreuve", "Exam"]
        }
    }

    static func defaultAssessments(for language: AppLanguage) -> [AssessmentKind] {
        let weights: [Double] = [1, 2, 3, 3]
        return zip(defaultAssessmentNames(for: language), weights).map { AssessmentKind(name: $0.0, coefficient: $0.1) }
    }

    init() {
        assessments = AppPreferences.defaultAssessments(for: .system)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = AppPreferences()
        role = try container.decodeIfPresent(AppRole.self, forKey: .role) ?? fallback.role
        theme = try container.decodeIfPresent(AppTheme.self, forKey: .theme) ?? fallback.theme
        language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? fallback.language
        decimal = try container.decodeIfPresent(DecimalPreference.self, forKey: .decimal) ?? fallback.decimal
        date = try container.decodeIfPresent(DatePreference.self, forKey: .date) ?? fallback.date
        historyEnabled = try container.decodeIfPresent(Bool.self, forKey: .historyEnabled) ?? fallback.historyEnabled
        scale = try container.decodeIfPresent(GradeScaleKind.self, forKey: .scale) ?? fallback.scale
        minimum = try container.decodeIfPresent(Double.self, forKey: .minimum) ?? fallback.minimum
        maximum = try container.decodeIfPresent(Double.self, forKey: .maximum) ?? fallback.maximum
        passing = try container.decodeIfPresent(Double.self, forKey: .passing) ?? fallback.passing
        precision = try container.decodeIfPresent(Int.self, forKey: .precision) ?? fallback.precision
        roundingIncrement = try container.decodeIfPresent(Double.self, forKey: .roundingIncrement) ?? fallback.roundingIncrement
        rounding = try container.decodeIfPresent(GradeRounding.self, forKey: .rounding) ?? fallback.rounding
        useCoefficients = try container.decodeIfPresent(Bool.self, forKey: .useCoefficients) ?? fallback.useCoefficients
        assessments = try container.decodeIfPresent([AssessmentKind].self, forKey: .assessments) ?? fallback.assessments
        letters = try container.decodeIfPresent([LetterMark].self, forKey: .letters) ?? fallback.letters
        method = try container.decodeIfPresent(GradingMethod.self, forKey: .method) ?? fallback.method
        threshold = try container.decodeIfPresent(Double.self, forKey: .threshold) ?? fallback.threshold
        anchorOne = try container.decodeIfPresent(Double.self, forKey: .anchorOne) ?? fallback.anchorOne
        anchorFour = try container.decodeIfPresent(Double.self, forKey: .anchorFour) ?? fallback.anchorFour
        anchorSix = try container.decodeIfPresent(Double.self, forKey: .anchorSix) ?? fallback.anchorSix
    }

    var role: AppRole = .student
    var theme: AppTheme = .system
    var language: AppLanguage = .system
    var decimal: DecimalPreference = .system
    var date: DatePreference = .system
    var historyEnabled = true
    var scale: GradeScaleKind = .numeric
    var minimum = 1.0
    var maximum = 6.0
    var passing = 4.0
    var precision = 2
    /// Zero uses the displayed decimal precision; other values round to that increment.
    var roundingIncrement = 0.0
    var rounding: GradeRounding = .nearest
    var useCoefficients = true
    var method: GradingMethod = .federal
    /// Ratio (0–1) of the score needed for the passing grade.
    var threshold = 0.6
    var anchorOne = 0.0
    var anchorFour = 0.6
    var anchorSix = 1.0
    var assessments: [AssessmentKind] = AppPreferences.defaultAssessments(for: .system)
    var letters: [LetterMark] = [
        LetterMark(label: "A", value: 6), LetterMark(label: "B", value: 5),
        LetterMark(label: "C", value: 4), LetterMark(label: "D", value: 3),
        LetterMark(label: "E", value: 2), LetterMark(label: "F", value: 1)
    ]

    var isValid: Bool {
        minimum.isFinite && maximum.isFinite && passing.isFinite && minimum < maximum &&
        (minimum...maximum).contains(passing) && (0...4).contains(precision) &&
        roundingIncrement.isFinite && roundingIncrement >= 0 &&
        !assessments.isEmpty && assessments.allSatisfy { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.coefficient.isFinite && $0.coefficient > 0 } &&
        Set(assessments.map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }).count == assessments.count &&
        (scale == .numeric || (!letters.isEmpty && letters.allSatisfy { !$0.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.value.isFinite && (minimum...maximum).contains($0.value) } && Set(letters.map { $0.label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }).count == letters.count))
    }
}

@MainActor
final class AppSettings: ObservableObject {
    private let key = "iBaremes.preferences.v1"
    @Published var values: AppPreferences {
        didSet {
            guard let data = try? JSONEncoder().encode(values) else { return }
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(AppPreferences.self, from: data), saved.isValid {
            values = saved
        } else { values = AppPreferences() }
    }

    var locale: Locale {
        switch values.language.resolved {
        case .fr: return Locale(identifier: "fr_CH")
        case .de: return Locale(identifier: "de_DE")
        case .gsw: return Locale(identifier: "de_CH")
        default: return .autoupdatingCurrent
        }
    }

    var language: AppLanguage { values.language.resolved }

    /// Translates English copy into the selected language. Missing entries fall back to English.
    func t(_ english: String) -> String {
        guard let entry = Localization.table[english] else { return english }
        switch language {
        case .fr: return entry.fr
        case .de: return entry.de
        case .gsw: return entry.gsw
        default: return english
        }
    }

    func t(_ english: String, _ arguments: CVarArg...) -> String {
        String(format: t(english), arguments: arguments)
    }

    func title(for role: AppRole) -> String {
        switch role {
        case .student: return t("Student")
        case .teacher: return t("Teacher")
        }
    }

    func title(for theme: AppTheme) -> String {
        switch theme {
        case .system: return t("System")
        case .light: return t("Light")
        case .dark: return t("Dark")
        }
    }

    func title(for language: AppLanguage) -> String {
        switch language {
        case .system: return t("System")
        case .en: return t("English")
        case .fr: return t("French")
        case .de: return t("German")
        case .gsw: return t("Swiss German")
        }
    }

    func title(for scale: GradeScaleKind) -> String {
        scale == .numeric ? t("Numeric") : t("Letters")
    }

    func title(for rounding: GradeRounding) -> String {
        switch rounding {
        case .nearest: return t("Nearest")
        case .up: return t("Up")
        case .down: return t("Down")
        }
    }

    func title(for decimal: DecimalPreference) -> String {
        switch decimal {
        case .system: return t("System")
        case .dot: return t("Dot (.)")
        case .comma: return t("Comma (,)")
        }
    }

    func title(for date: DatePreference) -> String {
        switch date {
        case .system: return t("System")
        case .short: return t("Short")
        case .long: return t("Long")
        }
    }

    /// Applies a grading method's scale to the stored preferences.
    func apply(_ method: GradingMethod) {
        var updated = values
        updated.method = method
        let scale = method.scale
        updated.minimum = scale.minimum
        updated.maximum = scale.maximum
        updated.passing = scale.passing
        updated.scale = method == .letters ? .letters : .numeric
        updated.precision = method == .france20 ? 1 : 2
        values = updated
    }

    func grade(forRatio ratio: Double, method: GradingMethod? = nil, threshold: Double? = nil) -> Double? {
        let chosen = method ?? values.method
        return chosen.rounded(
            ratio: ratio,
            threshold: threshold ?? values.threshold,
            anchors: (values.anchorOne, values.anchorFour, values.anchorSix)
        )
    }

    func rounded(_ number: Double) -> Double {
        let step = values.roundingIncrement > 0 ? values.roundingIncrement : pow(10.0, -Double(values.precision))
        let units = number / step
        let rounded: Double
        switch values.rounding {
        case .nearest: rounded = units.rounded(.toNearestOrAwayFromZero)
        case .up: rounded = units.rounded(.up)
        case .down: rounded = units.rounded(.down)
        }
        return rounded * step
    }

    func formatted(_ number: Double, precision: Int? = nil) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = precision ?? values.precision
        formatter.maximumFractionDigits = precision ?? values.precision
        if values.decimal == .comma { formatter.decimalSeparator = "," }
        if values.decimal == .dot { formatter.decimalSeparator = "." }
        return formatter.string(from: NSNumber(value: rounded(number))) ?? String(number)
    }

    func localizedIssue(_ raw: String?) -> String {
        guard let raw, !raw.isEmpty else { return "" }
        let prefix = "This calculation could not be saved: "
        if raw.hasPrefix(prefix) {
            return t("This calculation could not be saved: %@", String(raw.dropFirst(prefix.count)))
        }
        return t(raw)
    }

    func compact(_ number: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        if values.decimal == .comma { formatter.decimalSeparator = "," }
        if values.decimal == .dot { formatter.decimalSeparator = "." }
        return formatter.string(from: NSNumber(value: number)) ?? String(number)
    }

    func inputString(_ number: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 6
        return formatter.string(from: NSNumber(value: number)) ?? String(number)
    }

    func gradeValue(_ input: String) -> Double? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if values.scale == .letters, let mark = values.letters.first(where: { $0.label.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            return mark.value
        }
        return GradeInput.number(trimmed)
    }
}
