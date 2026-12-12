import SwiftUI

/// The iPad sidebar: grouped rows with the brand colour on the current screen.
struct SidebarView: View {
    @ObservedObject var settings: AppSettings
    @Binding var selection: AppSection?
    var historyCount: Int

    @State private var showFeedback = false
    @Environment(\.isDuoLayout) private var isDuo

    private var current: AppSection { selection ?? .home }

    var body: some View {
        if isDuo {
            rail
                .sheet(isPresented: $showFeedback) { FeedbackView(settings: settings) }
        } else {
            sidebar
                .sheet(isPresented: $showFeedback) { FeedbackView(settings: settings) }
        }
    }

    /// Narrow icon rail for the Duo's open screen, where height is the scarce axis.
    private var rail: some View {
        VStack(spacing: 4) {
            Image("BrandMark")
                .resizable()
                .frame(width: 28, height: 28)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .padding(.top, 12)
                .padding(.bottom, 10)
                .accessibilityHidden(true)

            ForEach(AppSection.visible(for: settings.values.role)) { section in
                if section == .settings {
                    Divider().overlay(Brand.hairline).padding(.horizontal, 10).padding(.vertical, 4)
                    railRow(section)
                } else {
                    railRow(section, badge: section == .history ? historyCount : 0)
                }
            }

            Spacer(minLength: 6)

            Button {
                showFeedback = true
            } label: {
                railLabel(systemImage: "bubble.left", text: settings.t("Feedback"), selected: false, badge: 0)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 10)
        }
        .padding(.horizontal, 8)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Brand.surface)
    }

    private func railRow(_ section: AppSection, badge: Int = 0) -> some View {
        Button {
            selection = section
        } label: {
            railLabel(
                systemImage: section.systemImage,
                text: section.title(settings),
                selected: current == section,
                badge: badge
            )
        }
        .buttonStyle(.plain)
    }

    private func railLabel(systemImage: String, text: String, selected: Bool, badge: Int) -> some View {
        VStack(spacing: 3) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .medium))
                    .frame(width: 22, height: 20)
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 3)
                        .padding(.vertical, 1)
                        .background(Brand.accent, in: Capsule())
                        .offset(x: 7, y: -4)
                }
            }
            Text(text)
                .font(.system(size: 10, weight: selected ? .semibold : .regular))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
        }
        .foregroundStyle(selected ? .white : Brand.secondaryInk)
        .frame(maxWidth: .infinity)
        .frame(height: 44)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(selected ? Brand.blue : Color.clear)
        )
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    group { row(.home); row(.bareme) }
                    group(title: settings.t("Calculate")) { row(.average); row(.target); row(.scan) }
                    if settings.values.role == .teacher {
                        group(title: settings.t("Class")) { row(.teacher) }
                    }
                    group(title: settings.t("Library")) { row(.history, badge: historyCount) }
                }
                .padding(.horizontal, 12)
                .padding(.top, 6)
                .padding(.bottom, 18)
            }
            .scrollIndicators(.hidden)

            Divider().overlay(Brand.hairline)
            VStack(spacing: 4) {
                feedbackRow
                row(.settings)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Brand.surface)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Wordmark(size: 30)
            Text(settings.title(for: settings.values.role))
                .font(.system(size: 12))
                .foregroundStyle(Brand.secondaryInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 14)
    }

    private func group<Content: View>(title: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let title {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Brand.muted)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 2)
            }
            content()
        }
    }

    private func row(_ section: AppSection, badge: Int = 0) -> some View {
        let selected = current == section
        return Button {
            selection = section
        } label: {
            HStack(spacing: 12) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 15, weight: .medium))
                    .frame(width: 22)
                    .foregroundStyle(selected ? .white : Brand.muted)
                Text(section.title(settings))
                    .font(.system(size: 15, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? .white : Brand.ink)
                Spacer(minLength: 6)
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 12, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(selected ? .white.opacity(0.85) : Brand.muted)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? Brand.blue : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var feedbackRow: some View {
        Button {
            showFeedback = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "bubble.left")
                    .font(.system(size: 15, weight: .medium))
                    .frame(width: 22)
                    .foregroundStyle(Brand.muted)
                Text(settings.t("Feedback"))
                    .font(.system(size: 15))
                    .foregroundStyle(Brand.ink)
                Spacer(minLength: 6)
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
