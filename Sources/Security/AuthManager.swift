import Foundation
import LocalAuthentication
import SwiftUI

/// Gatekeeper for the app: locked at launch, unlocked by Face ID / Touch ID
/// with device-passcode fallback, and re-locked when the app leaves the foreground.
final class AuthManager: ObservableObject {
    /// UserDefaults key for the auto-lock timeout in seconds (non-secret setting).
    static let timeoutKey = "autoLockTimeoutSeconds"
    static let timeoutOptions: [Int] = [0, 30, 60, 300]

    @Published private(set) var isUnlocked = false
    @Published private(set) var isAuthenticating = false
    @Published private(set) var authError: String?

    private var leftActiveAt: Date?
    private var shouldAutoPrompt = true

    /// 0 means "lock as soon as the app goes to the background".
    var autoLockTimeout: Int {
        max(0, UserDefaults.standard.integer(forKey: Self.timeoutKey))
    }

    @MainActor
    func unlock() async {
        guard !isUnlocked, !isAuthenticating else { return }
        isAuthenticating = true
        authError = nil
        defer { isAuthenticating = false }

        let context = LAContext()
        context.localizedCancelTitle = "Huỷ"

        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            authError = "Thiết bị chưa đặt mật mã. Hãy bật mật mã (và Face ID / Touch ID) trong Cài đặt của iPhone để dùng ứng dụng."
            return
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Mở khoá để xem các tài khoản đã lưu"
            )
            if success {
                leftActiveAt = nil
                isUnlocked = true
            }
        } catch let error as LAError {
            switch error.code {
            case .userCancel, .appCancel, .systemCancel:
                authError = nil
            default:
                authError = "Xác thực không thành công. Vui lòng thử lại."
            }
        } catch {
            authError = "Xác thực không thành công. Vui lòng thử lại."
        }
    }

    /// Locks the app. Observers (RootView) clear decrypted data when isUnlocked becomes false.
    @MainActor
    func lock() {
        isUnlocked = false
        leftActiveAt = nil
        shouldAutoPrompt = true
    }

    /// Shows the system prompt once per lock, only while the scene is active.
    @MainActor
    func autoPromptIfNeeded() {
        guard !isUnlocked, !isAuthenticating, shouldAutoPrompt else { return }
        shouldAutoPrompt = false
        Task { @MainActor in
            await self.unlock()
        }
    }

    @MainActor
    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            if isUnlocked, let since = leftActiveAt, autoLockTimeout > 0 {
                if Date().timeIntervalSince(since) >= Double(autoLockTimeout) {
                    lock()
                }
            }
            leftActiveAt = nil
        case .inactive:
            if isUnlocked && leftActiveAt == nil {
                leftActiveAt = Date()
            }
        case .background:
            if isUnlocked {
                if leftActiveAt == nil {
                    leftActiveAt = Date()
                }
                if autoLockTimeout == 0 {
                    lock()
                }
            } else {
                // Prompt again automatically the next time the user returns.
                shouldAutoPrompt = true
            }
        @unknown default:
            lock()
        }
    }
}
