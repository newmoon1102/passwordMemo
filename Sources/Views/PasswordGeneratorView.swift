import SwiftUI

struct PasswordGeneratorView: View {
    private let onUse: ((String) -> Void)?

    @State private var length: Double = 16
    @State private var useUppercase = true
    @State private var useLowercase = true
    @State private var useDigits = true
    @State private var useSymbols = true
    @State private var password = ""
    @State private var copied = false

    init(onUse: ((String) -> Void)? = nil) {
        self.onUse = onUse
    }

    var body: some View {
        Form {
            Section("Mật khẩu mới") {
                Text(password)
                    .font(.title3.monospaced())
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    regenerate()
                } label: {
                    Label("Tạo lại", systemImage: "arrow.clockwise")
                }

                Button {
                    Clipboard.copy(password)
                    copied = true
                } label: {
                    Label(copied ? "Đã sao chép (tự xoá sau 60 giây)" : "Sao chép", systemImage: "doc.on.doc")
                }
            }

            Section("Tuỳ chọn") {
                VStack(alignment: .leading) {
                    Text("Độ dài: \(Int(length)) ký tự")
                    Slider(value: $length, in: 8...32, step: 1)
                }
                Toggle("Chữ hoa (A-Z)", isOn: $useUppercase)
                Toggle("Chữ thường (a-z)", isOn: $useLowercase)
                Toggle("Chữ số (0-9)", isOn: $useDigits)
                Toggle("Ký hiệu (!@#…)", isOn: $useSymbols)
            }

            if let onUse {
                Section {
                    Button("Dùng mật khẩu này") {
                        onUse(password)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle("Tạo mật khẩu")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if password.isEmpty {
                regenerate()
            }
        }
        .onChange(of: length) { regenerate() }
        .onChange(of: useUppercase) { optionsChanged() }
        .onChange(of: useLowercase) { optionsChanged() }
        .onChange(of: useDigits) { optionsChanged() }
        .onChange(of: useSymbols) { optionsChanged() }
    }

    private func optionsChanged() {
        // Keep at least one character group enabled.
        if !useUppercase && !useLowercase && !useDigits && !useSymbols {
            useLowercase = true
        }
        regenerate()
    }

    private func regenerate() {
        password = PasswordGenerator.generate(
            length: Int(length),
            useUppercase: useUppercase,
            useLowercase: useLowercase,
            useDigits: useDigits,
            useSymbols: useSymbols
        )
        copied = false
    }
}
