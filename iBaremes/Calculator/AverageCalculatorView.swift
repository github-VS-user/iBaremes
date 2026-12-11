import SwiftUI

private enum CalculatorField: Hashable {
    case grade(UUID)
    case coefficient(UUID)
}

struct AverageCalculatorView: View {
    @ObservedObject var model: CalculatorViewModel
    @ObservedObject var settings: AppSettings
    var onScan: () -> Void
    var onSave: (AverageSnapshot, String) -> Void
    @FocusState private var focusedField: CalculatorField?
    @State private var showingResetConfirmation = false
    @Environment(\.isWideLayout) private var isWide

    private var preferences: AppPreferences { settings.values }
    private var average: Double? { model.average(settings: settings) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                hero
                gradesSection
                actions
                PrivacyFootnote(text: settings.t("Everything is calculated and stored on this device."))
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
        .navigationTitle(settings.t("Average"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(settings.t("Clear grades"), role: .destructive) { showingResetConfirmation = true }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(settings.t("Done")) { focusedField = nil }
            }
        }
        .confirmationDialog(settings.t("Clear all grades?"), isPresented: $showingResetConfirmation, titleVisibility: .visible) {
            Button(settings.t("Clear grades"), role: .destructive) {
                focusedField = nil
                model.reset()
                setFirstTypeIfNeeded()
            }
            Button(settings.t("Cancel"), role: .cancel) { }
        } message: {
            Text(settings.t("This clears the current calculation."))
        }
        .onAppear(perform: setFirstTypeIfNeeded)
    }

    private func setFirstTypeIfNeeded() {
        guard model.rows.count == 1, model.rows[0].assessmentID == nil,
              model.rows[0].grade.isEmpty, let first = preferences.assessments.first else { return }
        model.rows[0].assessmentID = first.id
        model.rows[0].coefficient = settings.inputString(first.coefficient)
    }

    private var hero: some View {
        HeroPanel {
            VStack(alignment: .leading, spacing: 14) {
                Text(settings.t("Weighted average"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))

                if let average {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(settings.formatted(average))
                            .font(.system(size: 50, weight: .semibold))
                            .tracking(-1.8)
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text("/ \(settings.inputString(preferences.maximum))")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    GradeScaleStrip(
                        fraction: fraction(for: average),
                        passFraction: passFraction,
                        minimumLabel: settings.inputString(preferences.minimum),
                        maximumLabel: settings.inputString(preferences.maximum)
                    )
                    .padding(.top, 2)
                    Text(average >= preferences.passing ? settings.t("At or above the passing grade") : settings.t("Below the passing grade"))
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.78))
                } else {
                    Text(model.hasInvalidEntries(settings: settings) ? settings.t("Check your grades") : settings.t("Add your grades"))
                        .font(.system(size: 30, weight: .semibold))
                        .tracking(-0.8)
                        .foregroundStyle(.white)
                    Text(model.hasInvalidEntries(settings: settings)
                         ? settings.t("Fix the highlighted entries to see your average.")
                         : settings.t("Enter a grade to get started."))
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.78))
                }

                HStack(spacing: 10) {
                    if preferences.historyEnabled, let average {
                        Button {
                            onSave(AverageSnapshot(rows: model.rows, preferences: preferences), settings.formatted(average))
                        } label: {
                            Label(settings.t("Save"), systemImage: "bookmark")
                        }
                        .buttonStyle(HeroButtonStyle())
                    }
                    Spacer()
                    Text(average == nil
                         ? settings.t("Coefficients optional")
                         : settings.t("%d grades", model.validEntries(settings: settings).count) + " · " + settings.t("coef %@", settings.compact(totalCoefficient)))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(.top, 2)
            }
        }
    }

    private var totalCoefficient: Double {
        model.validEntries(settings: settings).reduce(0) { $0 + $1.coefficient }
    }

    private func fraction(for value: Double) -> Double {
        let span = preferences.maximum - preferences.minimum
        guard span > 0 else { return 0 }
        return (value - preferences.minimum) / span
    }

    private var passFraction: Double { fraction(for: preferences.passing) }

    private var gradesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: settings.t("Grades"), subtitle: settings.t("Pick a type, then enter the grade and its coefficient."))

            VStack(spacing: 0) {
                ForEach($model.rows) { $row in
                    GradeEditorRow(row: $row, settings: settings, focusedField: $focusedField) {
                        focusedField = nil
                        model.removeRow(id: row.id)
                    }
                    if row.id != model.rows.last?.id {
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
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button { model.addRow(settings: settings) } label: {
                Label(settings.t("Add grade"), systemImage: "plus")
            }
            .buttonStyle(BrandButtonStyle())

            Button(action: onScan) {
                Label(settings.t("Import from an image"), systemImage: "doc.viewfinder")
            }
            .buttonStyle(QuietButtonStyle())
        }
    }
}

private struct GradeEditorRow: View {
    @Binding var row: GradeRow
    @ObservedObject var settings: AppSettings
    @FocusState.Binding var focusedField: CalculatorField?
    var remove: () -> Void

    private var preferences: AppPreferences { settings.values }

    private var typeName: String {
        preferences.assessments.first { $0.id == row.assessmentID }?.name ?? settings.t("Custom")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Menu {
                    ForEach(preferences.assessments) { kind in
                        Button(kind.name) {
                            row.assessmentID = kind.id
                            row.coefficient = settings.inputString(kind.coefficient)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(typeName)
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

                Button(role: .destructive, action: remove) {
                    Image(systemName: "trash")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Brand.secondaryInk)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(settings.t("Remove grade"))
            }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .bottom, spacing: 12) {
                    gradeField
                    if preferences.useCoefficients { coefficientField }
                }
                VStack(alignment: .leading, spacing: 12) {
                    gradeField
                    if preferences.useCoefficients { coefficientField }
                }
            }

            if let error = GradeInput.error(for: row, settings: settings) {
                Label(LocalizedStringKey(error), systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Brand.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
    }

    private var gradeField: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(text: preferences.scale == .letters ? settings.t("Grade or letter") : settings.t("Grade"))
            TextField("0.0", text: $row.grade)
                .font(.system(.body, weight: .semibold))
                .keyboardType(preferences.scale == .letters ? .default : .decimalPad)
                .field()
                .focused($focusedField, equals: .grade(row.id))
                .accessibilityLabel(settings.t("Grade"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var coefficientField: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(text: settings.t("Coefficient"))
            TextField("1", text: $row.coefficient)
                .font(.system(.body, weight: .semibold))
                .multilineTextAlignment(.center)
                .keyboardType(.decimalPad)
                .field()
                .frame(width: 108)
                .focused($focusedField, equals: .coefficient(row.id))
                .accessibilityLabel(settings.t("Coefficient"))
                .accessibilityHint("A higher coefficient makes this grade count more.")
        }
    }
}
