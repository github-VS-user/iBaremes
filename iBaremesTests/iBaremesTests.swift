import XCTest
@testable import iBaremes

@MainActor
final class GradeCalculatorTests: XCTestCase {
    func defaultSettings() -> AppSettings {
        let settings = AppSettings()
        settings.values = AppPreferences()
        return settings
    }

    func testWeightedAverageMatchesSpecificationExample() {
        let entries = [
            WeightedGrade(grade: 6, coefficient: 1),
            WeightedGrade(grade: 5.5, coefficient: 2),
            WeightedGrade(grade: 5, coefficient: 3)
        ]
        XCTAssertEqual(GradeCalculator.weightedAverage(entries) ?? .nan, 32.0 / 6.0, accuracy: 0.0000001)
    }

    func testEmptyAndInvalidEntriesAreRejected() {
        XCTAssertNil(GradeCalculator.weightedAverage([]))
        XCTAssertNil(GradeCalculator.weightedAverage([WeightedGrade(grade: 0, coefficient: 1)]))
        XCTAssertNil(GradeCalculator.weightedAverage([WeightedGrade(grade: 6.1, coefficient: 1)]))
        XCTAssertNil(GradeCalculator.weightedAverage([WeightedGrade(grade: 5, coefficient: 0)]))
        XCTAssertNil(GradeCalculator.weightedAverage([WeightedGrade(grade: 5, coefficient: -1)]))
        XCTAssertNil(GradeCalculator.weightedAverage([WeightedGrade(grade: .nan, coefficient: 1)]))
        XCTAssertNil(GradeCalculator.weightedAverage([WeightedGrade(grade: 5, coefficient: .infinity)]))
    }

    func testFractionalWeightsAndCustomRange() {
        let entries = [WeightedGrade(grade: 10, coefficient: 0.5), WeightedGrade(grade: 20, coefficient: 1.5)]
        XCTAssertEqual(GradeCalculator.weightedAverage(entries, gradeRange: 0...20) ?? .nan, 17.5, accuracy: 0.0000001)
    }

    func testDecimalSeparatorsAndInvalidNumbers() {
        XCTAssertEqual(GradeInput.number(" 5,5 "), 5.5)
        XCTAssertEqual(GradeInput.number("5.5"), 5.5)
        XCTAssertNil(GradeInput.number("5,5,5"))
        XCTAssertNil(GradeInput.number("1e2"))
        XCTAssertNil(GradeInput.number(""))
    }

    func testEmptyRowsAreIgnoredAndInvalidRowsBlockTheResult() {
        let settings = defaultSettings()
        let model = CalculatorViewModel()
        model.rows[0].grade = "5"
        model.addRow(settings: settings)
        XCTAssertEqual(model.average(settings: settings) ?? .nan, 5, accuracy: 0.0000001)

        model.rows[1].grade = "7"
        XCTAssertTrue(model.hasInvalidEntries(settings: settings))
        XCTAssertNil(model.average(settings: settings))

        model.rows[1].grade = "4"
        model.rows[1].coefficient = "0"
        XCTAssertNil(model.average(settings: settings))

        model.rows[1].coefficient = "2"
        XCTAssertEqual(model.average(settings: settings) ?? .nan, 13.0 / 3.0, accuracy: 0.0000001)

        model.reset()
        XCTAssertNil(model.average(settings: settings))
        XCTAssertEqual(model.rows.count, 1)
    }

    func testLetterScaleAcceptsLetters() {
        let settings = defaultSettings()
        settings.values.scale = .letters
        settings.values.minimum = 1
        settings.values.maximum = 6
        XCTAssertEqual(settings.gradeValue("B") ?? .nan, 5, accuracy: 0.0000001)
        XCTAssertEqual(settings.gradeValue("b") ?? .nan, 5, accuracy: 0.0000001)
        XCTAssertNil(settings.gradeValue("Z"))
    }

    func testAssessmentDefaults() {
        XCTAssertEqual(AssessmentType.control.defaultCoefficient, "1")
        XCTAssertEqual(AssessmentType.test.defaultCoefficient, "2")
        XCTAssertEqual(AssessmentType.assessment.defaultCoefficient, "3")
        XCTAssertEqual(AssessmentType.exam.defaultCoefficient, "3")
    }
}

@MainActor
final class TargetCalculatorTests: XCTestCase {
    let range = 1.0...6.0

    func testRequiredGradeWithExistingAverage() {
        let result = TargetCalculator.solve(
            current: [WeightedGrade(grade: 4.8, coefficient: 5)],
            futureWeights: [2],
            target: 5,
            range: range
        )
        XCTAssertEqual(result?.requiredGrade ?? .nan, 5.5, accuracy: 0.0000001)
        XCTAssertEqual(result?.currentAverage ?? .nan, 4.8, accuracy: 0.0000001)
        XCTAssertEqual(result?.maximumAverage ?? .nan, 36.0 / 7.0, accuracy: 0.0000001)
        XCTAssertEqual(result?.alreadyReached, false)
        XCTAssertEqual(result?.achievable, true)
    }

    func testAlreadyReachedTarget() {
        let result = TargetCalculator.solve(
            current: [WeightedGrade(grade: 5.5, coefficient: 4)],
            futureWeights: [2],
            target: 5,
            range: range
        )
        XCTAssertEqual(result?.alreadyReached, true)
        XCTAssertEqual(result?.requiredGrade ?? .nan, 4.0, accuracy: 0.0000001)
    }

    func testImpossibleTarget() {
        let result = TargetCalculator.solve(
            current: [WeightedGrade(grade: 3, coefficient: 10)],
            futureWeights: [10],
            target: 6,
            range: range
        )
        XCTAssertEqual(result?.achievable, false)
        XCTAssertEqual(result?.requiredGrade ?? .nan, 9, accuracy: 0.0000001)
        XCTAssertEqual(result?.maximumAverage ?? .nan, 4.5, accuracy: 0.0000001)
    }

    func testNoCurrentGradesNeedsTheTargetItself() {
        let result = TargetCalculator.solve(current: [], futureWeights: [3], target: 5, range: range)
        XCTAssertEqual(result?.requiredGrade ?? .nan, 5, accuracy: 0.0000001)
        XCTAssertNil(result?.currentAverage)
        XCTAssertEqual(result?.achievable, true)
    }

    func testMultipleFutureWeightsAreCombined() {
        let result = TargetCalculator.solve(
            current: [WeightedGrade(grade: 4, coefficient: 2)],
            futureWeights: [1, 3],
            target: 5,
            range: range
        )
        XCTAssertEqual(result?.requiredGrade ?? .nan, 5.5, accuracy: 0.0000001)
    }

    func testOutOfRangeTargetIsRejected() {
        XCTAssertNil(TargetCalculator.solve(current: [], futureWeights: [1], target: 7, range: range))
        XCTAssertNil(TargetCalculator.solve(current: [], futureWeights: [], target: 5, range: range))
    }
}

@MainActor
final class OCRParserTests: XCTestCase {
    func testParserExtractsGradesAndSkipsYears() {
        let lines = [
            RecognizedLine(text: "Maths 5.5 coef 2", confidence: 0.9),
            RecognizedLine(text: "2026", confidence: 0.9),
            RecognizedLine(text: "Test 4,5", confidence: 0.4)
        ]
        let types = [AssessmentKind(name: "Test", coefficient: 2)]
        let result = GradeTextParser.candidates(from: lines, minimum: 1, maximum: 6, types: types)
        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result.first?.gradeText, "5.5")
        XCTAssertEqual(result.first?.coefficientText, "2")
        XCTAssertEqual(result.last?.gradeText, "4.5")
        XCTAssertEqual(result.last?.typeName, "Test")
    }

    func testParserIgnoresOutOfRangeNumbers() {
        let lines = [RecognizedLine(text: "Room 204", confidence: 1)]
        XCTAssertTrue(GradeTextParser.candidates(from: lines, minimum: 1, maximum: 6, types: []).isEmpty)
    }
}

@MainActor
final class LocalizationTests: XCTestCase {
    func testEveryEntryHasThreeLanguages() {
        XCTAssertFalse(Localization.table.isEmpty)
        for (key, entry) in Localization.table {
            XCTAssertFalse(entry.fr.trimmingCharacters(in: .whitespaces).isEmpty, "French missing for \(key)")
            XCTAssertFalse(entry.de.trimmingCharacters(in: .whitespaces).isEmpty, "German missing for \(key)")
            XCTAssertFalse(entry.gsw.trimmingCharacters(in: .whitespaces).isEmpty, "Swiss German missing for \(key)")
        }
    }

    func testSwissGermanNeverUsesEszett() {
        for (key, entry) in Localization.table {
            XCTAssertFalse(entry.gsw.contains("ß"), "Eszett in Swiss German for \(key)")
        }
    }

    func testLanguageFallsBackToEnglish() {
        let settings = AppSettings()
        settings.values = AppPreferences()
        settings.values.language = .fr
        XCTAssertEqual(settings.t("History"), "Historique")
        settings.values.language = .de
        XCTAssertEqual(settings.t("History"), "Verlauf")
        settings.values.language = .gsw
        XCTAssertEqual(settings.t("Average"), "Durchschnitt")
        settings.values.language = .en
        XCTAssertEqual(settings.t("History"), "History")
        XCTAssertEqual(settings.t("A key that does not exist"), "A key that does not exist")
    }
}

@MainActor
final class GradingMethodTests: XCTestCase {
    func testFederalFormula() {
        XCTAssertEqual(GradingMethod.federal.grade(ratio: 0) ?? .nan, 1, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.federal.grade(ratio: 0.6) ?? .nan, 4, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.federal.grade(ratio: 1) ?? .nan, 6, accuracy: 0.0001)
    }

    func testGenevaFormula() {
        XCTAssertEqual(GradingMethod.geneva.grade(ratio: 0) ?? .nan, 1.5, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.geneva.grade(ratio: 1) ?? .nan, 6, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.geneva.rounded(ratio: 0.6) ?? .nan, 4, accuracy: 0.0001)
    }

    func testLinearSix() {
        XCTAssertEqual(GradingMethod.linear6.grade(ratio: 0) ?? .nan, 0, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.linear6.grade(ratio: 0.5) ?? .nan, 3, accuracy: 0.0001)
    }

    func testThresholdIsRegularAroundThePassMark() {
        XCTAssertEqual(GradingMethod.threshold.grade(ratio: 0, threshold: 0.6) ?? .nan, 1, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.threshold.grade(ratio: 0.3, threshold: 0.6) ?? .nan, 2.5, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.threshold.grade(ratio: 0.6, threshold: 0.6) ?? .nan, 4, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.threshold.grade(ratio: 0.8, threshold: 0.6) ?? .nan, 5, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.threshold.grade(ratio: 1, threshold: 0.6) ?? .nan, 6, accuracy: 0.0001)
    }

    func testThreeAnchors() {
        let anchors = (0.0, 0.6, 1.0)
        XCTAssertEqual(GradingMethod.anchors641.grade(ratio: 0, anchors: anchors) ?? .nan, 1, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.anchors641.grade(ratio: 0.6, anchors: anchors) ?? .nan, 4, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.anchors641.grade(ratio: 1, anchors: anchors) ?? .nan, 6, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.anchors641.grade(ratio: 0.3, anchors: anchors) ?? .nan, 2.5, accuracy: 0.0001)
    }

    func testRegularIntervals() {
        XCTAssertEqual(GradingMethod.intervals.grade(ratio: 0.05) ?? .nan, 1, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.intervals.grade(ratio: 0.55) ?? .nan, 3.5, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.intervals.grade(ratio: 1) ?? .nan, 6, accuracy: 0.0001)
    }

    func testFranceAndPercentage() {
        XCTAssertEqual(GradingMethod.france20.grade(ratio: 0.6) ?? .nan, 12, accuracy: 0.0001)
        XCTAssertEqual(GradingMethod.percentage.grade(ratio: 0.73) ?? .nan, 73, accuracy: 0.0001)
    }

    func testScalesMatchTheMethod() {
        XCTAssertEqual(GradingMethod.geneva.scale.minimum, 1.5)
        XCTAssertEqual(GradingMethod.france20.scale.maximum, 20)
        XCTAssertEqual(GradingMethod.percentage.scale.maximum, 100)
        XCTAssertEqual(GradingMethod.federal.scale.passing, 4)
        XCTAssertFalse(GradingMethod.letters.convertsScores)
        XCTAssertFalse(GradingMethod.custom.convertsScores)
    }
}
