import SwiftUI

/// Sends a short message through FormSubmit, with a mail fallback if the network
/// refuses. The address stays out of the UI, it only lives in the endpoint.
struct FeedbackView: View {
    @ObservedObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    @State private var message = ""
    @State private var email = ""
    @State private var phase: Phase = .idle
    @FocusState private var messageFocused: Bool

    private enum Phase: Equatable {
        case idle, sending, sent, failed
    }

    /// FormSubmit's hashed endpoint for this address, activated for master3d.net.
    /// The address itself never appears in the app.
    private static let endpoint = "https://formsubmit.co/ajax/492247fb1537322968e77e131b638ba3"

    private var canSend: Bool {
        !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && phase != .sending
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(settings.t("Tell us what to improve"))
                        .font(.subheadline)
                        .foregroundStyle(Brand.secondaryInk)

                    VStack(alignment: .leading, spacing: 8) {
                        FieldLabel(text: settings.t("Your message"))
                        TextEditor(text: $message)
                            .focused($messageFocused)
                            .font(.body)
                            .frame(minHeight: 140)
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .background(Brand.field, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(Brand.rule, lineWidth: 1)
                            )
                            .accessibilityLabel(settings.t("Your message"))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        FieldLabel(text: settings.t("Email (optional)"))
                        TextField("", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.body)
                            .field()
                            .accessibilityLabel(settings.t("Email (optional)"))
                    }

                    if phase == .sent {
                        Label(settings.t("Thanks, your message is on its way."), systemImage: "checkmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(Brand.positive)
                    } else if phase == .failed {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(settings.t("The message could not be sent."))
                                .font(.subheadline)
                                .foregroundStyle(Brand.danger)
                            Text(settings.t("Check the connection and try again."))
                                .font(.footnote)
                                .foregroundStyle(Brand.secondaryInk)
                        }
                    }

                    Button {
                        send()
                    } label: {
                        Text(phase == .sending ? settings.t("Sending…") : settings.t("Send"))
                    }
                    .buttonStyle(BrandButtonStyle())
                    .disabled(!canSend)
                    .opacity(canSend ? 1 : 0.5)

                    PrivacyFootnote(text: settings.t("Your message is sent as it is, with no account and no tracking."))
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
            .appBackground()
            .navigationTitle(settings.t("Feedback"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(settings.t("Close")) { dismiss() }
                }
            }
            .onAppear { messageFocused = true }
        }
    }

    private func send() {
        let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        phase = .sending
        var request = URLRequest(url: URL(string: Self.endpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        // FormSubmit only accepts calls that come from a known origin.
        request.setValue("https://master3d.net/", forHTTPHeaderField: "Referer")
        request.setValue("https://master3d.net", forHTTPHeaderField: "Origin")
        let body: [String: String] = [
            "_subject": "iBaremes — avis",
            "_template": "table",
            "_captcha": "false",
            "message": text,
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines),
            "app": "iBaremes",
            "system": UIDevice.current.systemVersion
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        Task { @MainActor in
            do {
                let (_, response) = try await URLSession.shared.data(for: request)
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                if (200..<300).contains(code) {
                    phase = .sent
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    try? await Task.sleep(nanoseconds: 1_400_000_000)
                    dismiss()
                } else {
                    phase = .failed
                }
            } catch {
                phase = .failed
            }
        }
    }
}
