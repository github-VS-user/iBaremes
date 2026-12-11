# AI_README

If you would like to edit this project with AI, follow these instructions.

## Project goal

iBaremes is a native iOS/iPadOS SwiftUI app for weighted averages, target grades, Swiss grading methods, OCR-based grade import, history, and class tools. The app works entirely on-device: do not add accounts, servers, tracking, advertising, or network dependencies unless the task explicitly requires it.

## Start every task this way

1. Read the relevant Swift files and tests before changing code.
2. Identify the smallest change that satisfies the request.
3. Preserve existing behavior outside the requested scope.
4. Reuse existing models, settings, view models, components, and localization instead of introducing parallel abstractions.
5. Check the final diff before finishing.

## Source map

- `iBaremes/Calculator/GradeCalculator.swift`: pure weighted-average and target calculations.
- `iBaremes/Calculator/CalculatorViewModel.swift`: average-screen state, validation, and row conversion.
- `iBaremes/Calculator/AverageCalculatorView.swift`: average UI.
- `iBaremes/Features/TargetCalculatorView.swift`: target UI and target-plan flow.
- `iBaremes/Features/OCRImportView.swift`: on-device image recognition UI.
- `iBaremes/Features/HistoryView.swift`: saved calculations UI.
- `iBaremes/Features/TeacherToolsView.swift`: class and teacher tools.
- `iBaremes/Design/GradingMethod.swift`: grading formulas and scales.
- `iBaremes/Design/Localization.swift`: English keys and French, German, and Swiss German translations.
- `iBaremes/Settings/AppSettings.swift`: preferences, persistence, localization, and grade conversion.
- `iBaremes/ContentView.swift`: top-level navigation and application state.
- `iBaremesTests/iBaremesTests.swift`: calculation, OCR parser, localization, and grading-method tests.

## Engineering rules

- Use Swift and SwiftUI consistently with the existing style.
- Keep calculation and validation logic in pure or testable types when practical.
- Keep `GradeCalculator` independent of SwiftUI.
- Values are normally kept as `Double`; round only for display unless a calculation explicitly requires a different step.
- Reject non-finite values and invalid ranges instead of silently clamping or guessing.
- Preserve decimal input support for both `.` and `,`.
- Preserve compact iPhone and regular iPad layouts.
- Use `@StateObject`, `@Published`, `@State`, and `@Environment` according to the existing state ownership patterns.
- Do not add new third-party packages.
- Do not add network requests or send grades, OCR images, or preferences off-device.
- Do not create files with manual Xcode project entries. Swift source files are normally added through Xcode so `iBaremes.xcodeproj/project.pbxproj` stays in sync.
- Do not edit `DerivedData`, `xcuserdata`, or build products.

## Localization

- Add all new user-facing text to `Localization.swift` with the English text as the key.
- Provide `fr`, `de`, and `gsw` translations.
- Never write a new visible label directly in a view.
- Do not put Eszett (`ß`) in Swiss German text.
- Missing translations fall back to English, but completed work must not rely on missing entries.
- Preserve placeholders exactly, for example `"%@"` or `"%d"`.
- Run localization tests when changing copy.

## Calculation and grading rules

- Weighted averages: positive coefficients only; grades must remain within the selected scale.
- Target calculations: total future weight must be valid and the result must account for both current and future grades.
- Grading methods: verify their formulas in `GradingMethod.swift`; do not add a new formula without a focused test.
- Swiss scales: preserve half-point display behavior unless the task explicitly changes rounding.
- Letters and custom scales: preserve their existing behavior and conversion rules.
- OCR results: never automatically trust recognized values. Keep the verification and out-of-range highlighting behavior.

## UI and accessibility

- Reuse existing theme values and SwiftUI components.
- Support light, dark, and preferred system appearance.
- Keep controls usable on iPhone and iPad.
- Preserve localization and Dynamic Type behavior.
- Use clear labels and system semantic actions for buttons and destructive operations.
- Do not add fixed screen dimensions that break compact or split layouts.

## Tests and validation

For calculation or grading changes, add or update focused XCTest cases in `iBaremesTests/iBaremesTests.swift`.

Before finishing:

1. Review the complete diff.
2. Run the iBaremes test suite in Xcode with **Product > Test** or `Cmd+U`.
3. Test the affected iPhone and iPad layouts and language settings.
4. Test invalid, empty, and boundary values for the touched logic.
5. If OCR behavior changed, test a clear photo, an unclear photo, and the on-device verification flow.

For command-line validation on macOS:

```bash
xcodebuild -project iBaremes.xcodeproj -scheme iBaremes -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17' test
```

If the requested simulator or Xcode version is unavailable, report that limitation instead of substituting an unverified result.

## Git workflow

- Work on a focused branch.
- Do not include generated folders or user-specific Xcode files.
- Use a short imperative commit message.
- Keep commits limited to related files.
- Example:

```bash
git switch -c fix-grade-calculation
git add <changed-files>
git commit -m "Fix grade calculation edge case"
git push -u origin fix-grade-calculation
```

Do not use destructive reset or checkout operations. Never commit `.xcuserdata`, `DerivedData`, or build output.

## Definition of done

- The requested behavior is implemented completely.
- Existing behavior is preserved.
- New text is localized.
- Relevant tests pass or the remaining limitation is stated precisely.
- No secrets, private data, or generated artifacts were added.
- The diff contains only intentional changes.
