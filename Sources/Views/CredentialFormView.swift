import SwiftUI
import PhotosUI

/// Add (existing == nil) or edit a credential.
struct CredentialFormView: View {
    let existing: Credential?

    @EnvironmentObject private var vault: VaultStore
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var username: String
    @State private var password: String
    @State private var url: String
    @State private var note: String
    @State private var attachments: [Attachment]
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var showingCamera = false
    @State private var showPassword = false
    @State private var showingGenerator = false
    @State private var errorMessage: String?

    init(existing: Credential?) {
        self.existing = existing
        _title = State(initialValue: existing?.title ?? "")
        _username = State(initialValue: existing?.username ?? "")
        _password = State(initialValue: existing?.password ?? "")
        _url = State(initialValue: existing?.url ?? "")
        _note = State(initialValue: existing?.note ?? "")
        _attachments = State(initialValue: existing?.attachments ?? [])
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Tài khoản") {
                    TextField("Tên (vd: Gmail, Ngân hàng)", text: $title)
                    TextField("ID / Email / Tên đăng nhập", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Mật khẩu") {
                    HStack {
                        Group {
                            if showPassword {
                                TextField("Mật khẩu", text: $password)
                            } else {
                                SecureField("Mật khẩu", text: $password)
                            }
                        }
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(showPassword ? "Ẩn mật khẩu" : "Hiện mật khẩu")
                    }

                    Button {
                        showingGenerator = true
                    } label: {
                        Label("Tạo mật khẩu", systemImage: "wand.and.stars")
                    }
                }

                Section("Thông tin thêm (không bắt buộc)") {
                    TextField("Trang web", text: $url)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Ghi chú", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                        .autocorrectionDisabled()

                    attachmentsEditor
                }
            }
            .navigationTitle(existing == nil ? "Thêm tài khoản" : "Sửa tài khoản")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        save()
                    }
                    .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showingGenerator) {
                NavigationStack {
                    PasswordGeneratorView(onUse: { generated in
                        password = generated
                        showingGenerator = false
                    })
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Đóng") {
                                showingGenerator = false
                            }
                        }
                    }
                }
                .privacyShielded()
            }
            .alert(
                "Không thể lưu",
                isPresented: Binding(
                    get: { errorMessage != nil },
                    set: { if !$0 { errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    @ViewBuilder
    private var attachmentsEditor: some View {
        if !attachments.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(attachments) { attachment in
                        if let image = UIImage(data: attachment.data) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 80, height: 80)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(alignment: .topTrailing) {
                                    Button {
                                        attachments.removeAll { $0.id == attachment.id }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .symbolRenderingMode(.palette)
                                            .foregroundStyle(.white, .red)
                                            .font(.title3)
                                    }
                                    .buttonStyle(.borderless)
                                    .accessibilityLabel("Xoá hình ảnh")
                                    .offset(x: 6, y: -6)
                                }
                        }
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 6)
            }
        }
        PhotosPicker(
            selection: $pickerItems,
            maxSelectionCount: max(1, Attachment.maxCount - attachments.count),
            matching: .images
        ) {
            Label("Đính kèm hình ảnh (vd: mã QR)", systemImage: "qrcode")
        }
        .disabled(attachments.count >= Attachment.maxCount)
        .onChange(of: pickerItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                for item in items {
                    guard attachments.count < Attachment.maxCount else { break }
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let attachment = Attachment.make(from: data) {
                        attachments.append(attachment)
                    }
                }
                pickerItems = []
            }
        }
        if CameraPicker.isAvailable {
            Button {
                showingCamera = true
            } label: {
                Label("Chụp ảnh bằng camera", systemImage: "camera")
            }
            .disabled(attachments.count >= Attachment.maxCount)
            .fullScreenCover(isPresented: $showingCamera) {
                CameraPicker { data in
                    if attachments.count < Attachment.maxCount,
                       let attachment = Attachment.make(from: data) {
                        attachments.append(attachment)
                    }
                }
                .ignoresSafeArea()
                .privacyShielded()
            }
        }
        Text("Tối đa \(Attachment.maxCount) hình. Ảnh được mã hoá cùng dữ liệu trong ứng dụng.")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private func save() {
        var item = existing ?? Credential()
        item.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        item.username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        item.password = password
        let trimmedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        item.url = trimmedURL.isEmpty ? nil : trimmedURL
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        item.note = trimmedNote.isEmpty ? nil : trimmedNote
        item.attachments = attachments.isEmpty ? nil : attachments

        do {
            try vault.upsert(item)
            dismiss()
        } catch {
            errorMessage = VaultStore.describe(error)
        }
    }
}
