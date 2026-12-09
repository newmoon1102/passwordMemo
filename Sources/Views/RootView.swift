import SwiftUI

struct RootView: View {
    @EnvironmentObject private var auth: AuthManager
    @EnvironmentObject private var vault: VaultStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if auth.isUnlocked {
                VaultContainerView()
            } else {
                LockView()
            }
        }
        .privacyShielded()
        .onChange(of: scenePhase) { _, newPhase in
            auth.handleScenePhase(newPhase)
            if newPhase == .active {
                auth.autoPromptIfNeeded()
            }
        }
        .onChange(of: auth.isUnlocked) { _, unlocked in
            if unlocked {
                vault.load()
            } else {
                // Drop every decrypted credential from memory as soon as the app locks.
                vault.clear()
            }
        }
    }
}

/// Shows the list once the vault is decrypted, or an error screen if it cannot be read.
struct VaultContainerView: View {
    @EnvironmentObject private var vault: VaultStore

    var body: some View {
        switch vault.state {
        case .locked:
            ProgressView("Đang mở dữ liệu…")
        case .loaded:
            CredentialListView()
        case .failed(let message, let canReset):
            VaultErrorView(message: message, canReset: canReset)
        }
    }
}
