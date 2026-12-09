import SwiftUI

/// Shown when the vault exists but cannot be decrypted. Nothing is deleted automatically.
struct VaultErrorView: View {
    let message: String
    let canReset: Bool

    @EnvironmentObject private var vault: VaultStore
    @EnvironmentObject private var auth: AuthManager
    @State private var confirmReset = false

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
            Text("Không mở được dữ liệu")
                .font(.title2.bold())
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button("Thử lại") {
                vault.load()
            }
            .buttonStyle(.borderedProminent)

            Button("Khoá ứng dụng") {
                auth.lock()
            }

            if canReset {
                Button("Bắt đầu kho mới…", role: .destructive) {
                    confirmReset = true
                }
                .padding(.top, 12)
            }
        }
        .padding()
        .alert("Bắt đầu kho mới?", isPresented: $confirmReset) {
            Button("Bắt đầu kho mới", role: .destructive) {
                vault.resetAfterFailure()
            }
            Button("Huỷ", role: .cancel) { }
        } message: {
            Text("Tệp dữ liệu hiện tại sẽ được đổi tên và giữ lại (vẫn được mã hoá), nhưng ứng dụng sẽ bắt đầu với danh sách trống. Các tài khoản cũ sẽ không hiển thị nữa.")
        }
    }
}
