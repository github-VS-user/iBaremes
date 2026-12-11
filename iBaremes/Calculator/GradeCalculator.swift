import Foundation

/// A grade and the relative weight it contributes to the average.
struct WeightedGrade: Equatable {
    let grade: Double
    let coefficient: Double
}

/// Pure calculation logic. Values are rounded only when displayed.
enum GradeCalculator {
    static func weightedAverage(
        _ entries: [WeightedGrade],
        gradeRange: ClosedRange<Double> = 1...6
    ) -> Double? {
        guard !entries.isEmpty else { return nil }

        var weightedSum = 0.0
        var totalWeight = 0.0
        for entry in entries {
            guard entry.grade.isFinite, gradeRange.contains(entry.grade),
                  entry.coefficient.isFinite, entry.coefficient > 0 else { return nil }
            weightedSum += entry.grade * entry.coefficient
            totalWeight += entry.coefficient
        }
        guard weightedSum.isFinite, totalWeight.isFinite, totalWeight > 0 else { return nil }
        return weightedSum / totalWeight
    }
}

enum TargetCalculator {
    struct Result: Equatable {
        var currentAverage: Double?
        var requiredGrade: Double?
        var maximumAverage: Double
        var alreadyReached: Bool
        var achievable: Bool
    }

    static func solve(
        current: [WeightedGrade],
        futureWeights: [Double],
        target: Double,
        range: ClosedRange<Double>
    ) -> Result? {
        guard target.isFinite, range.contains(target) else { return nil }
        let sum = current.reduce(0) { $0 + $1.grade * $1.coefficient }
        let weight = current.reduce(0) { $0 + $1.coefficient }
        let future = futureWeights.reduce(0, +)
        guard sum.isFinite, weight.isFinite, future.isFinite, weight >= 0, future >= 0 else { return nil }
        guard weight + future > 0 else { return nil }

        let currentAverage = weight > 0 ? sum / weight : nil
        let maximumAverage = (sum + range.upperBound * future) / (weight + future)
        let alreadyReached = currentAverage.map { $0 >= target } ?? false
        var required: Double?
        if future > 0 { required = (target * (weight + future) - sum) / future }
        let achievable: Bool
        if let required {
            achievable = required <= range.upperBound
        } else {
            achievable = alreadyReached
        }
        return Result(
            currentAverage: currentAverage,
            requiredGrade: required,
            maximumAverage: maximumAverage,
            alreadyReached: alreadyReached,
            achievable: achievable
        )
    }
}
