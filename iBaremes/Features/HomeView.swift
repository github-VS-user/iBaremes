import SwiftUI

struct HomeView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var calculator: CalculatorViewModel
    var onNavigate: (AppSection) -> Void
    @Environment(\.isWideLayout) private var isWide

    private var preferences: AppPreferences { settings.values }
    private var average: Double? { calculator.average(settings: settings) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                hero
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeading(title: settings.t("Tools"))
                    toolsCard
                }
                PrivacyFootnote(text: settings.t("No account. Your grades stay on this device."))
            }
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
        .appBackground()
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        HStack {
            Wordmark()
            Spacer()
            Text(settings.title(for: preferences.role))
                .font(.caption.weight(.semibold))
                .foregroundStyle(Brand.secondaryInk)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Brand.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Brand.hairline, lineWidth: 1)
                )
        }
        .padding(.top, 6)
    }

    private var hero: some View {
        HeroPanel {
            VStack(alignment: .leading, spacing: 14) {
                Text(preferences.role == .teacher ? settings.t("Class scenario") : settings.t("Current average"))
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
                    Text(settings.t("No grades yet"))
                        .font(.system(size: 30, weight: .semibold))
                        .tracking(-0.8)
                        .foregroundStyle(.white)
                    Text(settings.t("Add your first grade to see your average."))
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.78))
                }

                HStack(spacing: 10) {
                    Button(average == nil ? settings.t("Add a grade") : settings.t("Open calculator")) { onNavigate(.average) }
                        .buttonStyle(HeroButtonStyle())
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer()
                    if average != nil {
                        Text(settings.t("%d grades", calculator.validEntries(settings: settings).count) + " · " + settings.t("coef %@", settings.compact(totalCoefficient)))
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    private func fraction(for value: Double) -> Double {
        let span = preferences.maximum - preferences.minimum
        guard span > 0 else { return 0 }
        return (value - preferences.minimum) / span
    }

    private var passFraction: Double { fraction(for: preferences.passing) }

    private var totalCoefficient: Double {
        calculator.validEntries(settings: settings).reduce(0) { $0 + $1.coefficient }
    }

    private var tools: [(title: String, detail: String, symbol: String, section: AppSection)] {
        var items: [(String, String, String, AppSection)] = [
            (settings.t("Grade table"), settings.t("Full table for a test"), "tablecells", .bareme),
            (settings.t("New average"), settings.t("Grades and coefficients"), "plus.forwardslash.minus", .average),
            (settings.t("What grade do I need?"), settings.t("Target and upcoming work"), "target", .target),
            (settings.t("Scan grades"), settings.t("Read a photo on this device"), "doc.viewfinder", .scan)
        ]
        if preferences.role == .teacher {
            items.append((settings.t("Class tools"), settings.t("Weighting and scenarios"), "person.3", .teacher))
        }
        items.append((settings.t("History"), settings.t("Saved calculations"), "clock.arrow.circlepath", .history))
        return items
    }

    private var toolsCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(tools.enumerated()), id: \.offset) { index, item in
                Button { onNavigate(item.3) } label: {
                    HStack(spacing: 14) {
                        Image(systemName: item.2)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Brand.accent)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.0)
                                .font(.system(.body, weight: .semibold))
                                .foregroundStyle(Brand.ink)
                            Text(item.1)
                                .font(.footnote)
                                .foregroundStyle(Brand.secondaryInk)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Brand.secondaryInk.opacity(0.55))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if index < tools.count - 1 {
                    Divider().overlay(Brand.hairline).padding(.leading, 54)
                }
            }
        }
        .padding(.vertical, 4)
        .background(Brand.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Brand.hairline, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 18, x: 0, y: 8)
    }
}
