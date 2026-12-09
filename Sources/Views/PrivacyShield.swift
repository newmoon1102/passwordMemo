import Combine
import SwiftUI
import UIKit

/// Covers content with an opaque view whenever the scene is not active
/// (so the app-switcher snapshot shows nothing) or while the screen is
/// being recorded / mirrored / shared.
struct PrivacyShieldModifier: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @State private var isCaptured = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if scenePhase != .active || isCaptured {
                    PrivacyShieldView(isCaptured: isCaptured)
                }
            }
            .onAppear {
                isCaptured = Self.currentlyCaptured()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIScreen.capturedDidChangeNotification)) { _ in
                isCaptured = Self.currentlyCaptured()
            }
    }

    private static func currentlyCaptured() -> Bool {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first
        return scene?.screen.isCaptured ?? false
    }
}

struct PrivacyShieldView: View {
    let isCaptured: Bool

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground)
                .ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.tint)
                Text("Sổ Mật Khẩu")
                    .font(.title2.bold())
                if isCaptured {
                    Text("Màn hình đang được ghi hoặc chia sẻ.\nNội dung đã được ẩn để bảo vệ bạn.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Apply to the root view and to every sheet's content (sheets are not covered by the root overlay).
    func privacyShielded() -> some View {
        modifier(PrivacyShieldModifier())
    }
}
