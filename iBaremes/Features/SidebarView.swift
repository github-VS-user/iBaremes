import SwiftUI

/// The iPad sidebar: grouped rows with the brand colour on the current screen.
struct SidebarView: View {
    @ObservedObject var settings: AppSettings
    @Binding var selection: AppSection?
    var historyCount: Int

    @State private var showFeedback = false

    private var current: AppSection { selection ?? .home }

    var body: some View {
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
        .sheet(isPresented: $showFeedback) {
            FeedbackView(settings: settings)
        }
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
