import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var auth: AuthManager
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AuthManager.timeoutKey) private var timeout: Int = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Tự động khoá", selection: $timeout) {
                        ForEach(AuthManager.timeoutOptions, id: \.self) { seconds in
                            Text(label(for: seconds)).tag(seconds)
                        }
                    }
                    Button("Khoá ngay", role: .destructive) {
                        auth.lock()
                    }
                } header: {
                    Text("Bảo mật")
                } footer: {
                    Text("Thời gian ứng dụng được phép ở chế độ nền trước khi phải mở khoá lại.")
                }

                Section("Công cụ") {
                    NavigationLink("Trình tạo mật khẩu") {
                        PasswordGeneratorView()
                    }
                }

                Section("Về bảo mật") {
                    Label("Dữ liệu được mã hoá AES-256-GCM và chỉ lưu trên iPhone này.", systemImage: "lock.doc")
                    Label("Khoá mã hoá nằm trong Keychain, chỉ dùng được khi iPhone đã đặt mật mã và không đồng bộ iCloud.", systemImage: "key")
                    Label("Tệp dữ liệu không được sao lưu lên iCloud/iTunes. Hãy tự ghi nhớ hoặc lưu dự phòng các mật khẩu quan trọng.", systemImage: "icloud.slash")
                    Label("Mật khẩu sao chép chỉ dán được trên máy này và tự xoá sau 60 giây.", systemImage: "doc.on.clipboard")
                    Label("Ứng dụng không dùng mạng, không thu thập dữ liệu.", systemImage: "wifi.slash")
                }

                Section {
                    LabeledContent("Phiên bản", value: appVersion)
                }
            }
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var appVersion: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0"
    }

    private func label(for seconds: Int) -> String {
        switch seconds {
        case 0:
            return "Ngay lập tức"
        case 30:
            return "Sau 30 giây"
        case 60:
            return "Sau 1 phút"
        case 300:
            return "Sau 5 phút"
        default:
            return "Sau \(seconds) giây"
        }
    }
}
