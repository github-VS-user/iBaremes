import Foundation

/// The grading systems offered by ibaremes.ch plus the Swiss cantonal scales.
/// Each method defines the scale used by the app and converts a score into a grade.
enum GradingMethod: String, Codable, CaseIterable, Identifiable {
    case federal
    case linear6
    case geneva
    case threshold
    case intervals
    case faults
    case anchors641
    case percentage
    case france20
    case letters
    case custom

    var id: Self { self }

    enum Region: String {
        case switzerland
        case other
    }

    var region: Region {
        switch self {
        case .france20, .letters, .custom: return .other
        default: return .switzerland
        }
    }

    /// English key, translated through the app's phrase table.
    var titleKey: String {
        switch self {
        case .federal: return "Federal (×5 + 1)"
        case .linear6: return "Linear (×6)"
        case .geneva: return "Geneva (×4.5 + 1.5)"
        case .threshold: return "Pass threshold"
        case .intervals: return "Regular intervals"
        case .faults: return "By number of mistakes"
        case .anchors641: return "Three anchors 6–4–1"
        case .percentage: return "Percentage only"
        case .france20: return "France 0–20"
        case .letters: return "Letters A–F"
        case .custom: return "Custom scale"
        }
    }

    var detailKey: String {
        switch self {
        case .federal: return "Official federal barème, 1 to 6"
        case .linear6: return "Straight ×6, 0 to 6"
        case .geneva: return "Geneva scale, 1.5 to 6"
        case .threshold: return "Linear above and below the pass mark"
        case .intervals: return "Half-point steps across ten bands"
        case .faults: return "Score from the number of mistakes"
        case .anchors641: return "You set the 1, 4 and 6 thresholds"
        case .percentage: return "Shows the score in percent"
        case .france20: return "French scale, 0 to 20"
        case .letters: return "A to F mapping"
        case .custom: return "Your own minimum, maximum and pass mark"
        }
    }

    var scale: (minimum: Double, maximum: Double, passing: Double) {
        switch self {
        case .federal, .intervals, .faults, .anchors641, .letters, .custom:
            return (1, 6, 4)
        case .linear6:
            return (0, 6, 4)
        case .geneva:
            return (1.5, 6, 4)
        case .france20:
            return (0, 20, 10)
        case .threshold:
            return (1, 6, 4)
        case .percentage:
            return (0, 100, 60)
        }
    }

    /// Methods that turn a score into a grade. Letters and custom scales do not.
    var convertsScores: Bool {
        switch self {
        case .letters, .custom: return false
        default: return true
        }
    }

    var usesThreshold: Bool { self == .threshold }
    var usesAnchors: Bool { self == .anchors641 }
    var usesMistakes: Bool { self == .faults }

    /// The grade for a score ratio between 0 and 1.
    func grade(ratio: Double, threshold: Double = 0.6, anchors: (Double, Double, Double) = (0, 0.6, 1)) -> Double? {
        guard convertsScores, ratio.isFinite else { return nil }
        let r = min(1, max(0, ratio))
        let limit = 0.0001
        switch self {
        case .federal:
            return 1 + 5 * r
        case .linear6:
            return 6 * r
        case .geneva:
            return 1.5 + 4.5 * r
        case .threshold:
            let t = min(0.99, max(0.01, threshold))
            if r >= t { return 4 + 2 * (r - t) / max(limit, 1 - t) }
            return 1 + 3 * (r / t)
        case .intervals:
            return min(6, 1 + floor(r * 10) * 0.5)
        case .faults:
            return 1 + 5 * r
        case .anchors641:
            let a1 = min(max(0, anchors.0), 0.9)
            let a4 = min(max(a1 + 0.01, anchors.1), 0.98)
            let a6 = min(max(a4 + 0.01, anchors.2), 1)
            if r <= a1 { return 1 }
            if r <= a4 { return 1 + 3 * (r - a1) / max(limit, a4 - a1) }
            if r <= a6 { return 4 + 2 * (r - a4) / max(limit, a6 - a4) }
            return 6
        case .percentage:
            return r * 100
        case .france20:
            return 20 * r
        case .letters, .custom:
            return nil
        }
    }

    /// Grade rounded to the method's usual step (half points for Swiss scales).
    func rounded(ratio: Double, threshold: Double = 0.6, anchors: (Double, Double, Double) = (0, 0.6, 1)) -> Double? {
        guard let raw = grade(ratio: ratio, threshold: threshold, anchors: anchors) else { return nil }
        let step: Double
        switch self {
        case .france20: step = 0.1
        case .percentage: step = 1
        case .linear6: step = 0.1
        default: step = 0.5
        }
        return (raw / step).rounded() * step
    }

    var exampleThreshold: Double {
        switch self {
        case .custom: return 0.6
        default: return 0.6
        }
    }
}
