import SwiftUI

struct LockView: View {
    @EnvironmentObject private var auth: AuthManager
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "lock.shield.fill")
                .font(.system(size: 80))
                .foregroundStyle(.tint)

            Text("Sổ Mật Khẩu")
                .font(.largeTitle.bold())

            Text("Dữ liệu được mã hoá trên máy và chỉ mở được bằng Face ID / Touch ID hoặc mật mã của iPhone.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()

            if let message = auth.authError {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button {
                Task {
                    await auth.unlock()
                }
            } label: {
                Label("Mở khoá", systemImage: "faceid")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(auth.isAuthenticating)
            .padding(.horizontal, 32)
            .padding(.bottom, 48)
        }
        .onAppear {
            if scenePhase == .active {
                auth.autoPromptIfNeeded()
            }
        }
    }
}
