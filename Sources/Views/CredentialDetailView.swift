import SwiftUI

struct CredentialDetailView: View {
    let credentialID: UUID

    @EnvironmentObject private var vault: VaultStore
    @State private var isPasswordRevealed = false
    @State private var showingEdit = false
    @State private var toastMessage: String?
    @State private var viewingAttachment: Attachment?

    /// Fixed-length mask so the real password length is not revealed.
    private let maskedPassword = "••••••••••"

    var body: some View {
        if let item = vault.credentials.first(where: { $0.id == credentialID }) {
            content(for: item)
        } else {
            ContentUnavailableView("Không tìm thấy tài khoản", systemImage: "questionmark.folder")
        }
    }

    @ViewBuilder
    private func content(for item: Credential) -> some View {
        List {
            Section("ID / Tên đăng nhập") {
                HStack {
                    Text(item.username.isEmpty ? "—" : item.username)
                    Spacer()
                    Button {
                        copy(item.username, message: "Đã sao chép ID (tự xoá sau 60 giây)")
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.borderless)
                    .disabled(item.username.isEmpty)
                    .accessibilityLabel("Sao chép ID")
                }
            }

            Section("Mật khẩu") {
                HStack {
                    Text(isPasswordRevealed ? item.password : maskedPassword)
                        .font(.body.monospaced())
                    Spacer()
                    Button {
                        isPasswordRevealed.toggle()
                    } label: {
                        Image(systemName: isPasswordRevealed ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(isPasswordRevealed ? "Ẩn mật khẩu" : "Hiện mật khẩu")

                    Button {
                        copy(item.password, message: "Đã sao chép mật khẩu (tự xoá sau 60 giây)")
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.borderless)
                    .disabled(item.password.isEmpty)
                    .accessibilityLabel("Sao chép mật khẩu")
                }
            }

            if let url = item.url, !url.isEmpty {
                Section("Trang web") {
                    Text(url)
                }
            }

            if let note = item.note, !note.isEmpty {
                Section("Ghi chú") {
                    Text(note)
                }
            }

            if let attachments = item.attachments, !attachments.isEmpty {
                Section("Hình ảnh đính kèm") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(attachments) { attachment in
                                if let image = UIImage(data: attachment.data) {
                                    Button {
                                        viewingAttachment = attachment
                                    } label: {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 110, height: 110)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                    .buttonStyle(.borderless)
                                    .accessibilityLabel("Xem hình ảnh")
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            Section {
                Text("Cập nhật: \(item.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Sửa") {
                    showingEdit = true
                }
            }
        }
        .sheet(isPresented: $showingEdit) {
            CredentialFormView(existing: item)
                .privacyShielded()
        }
        .fullScreenCover(item: $viewingAttachment) { attachment in
            AttachmentViewer(attachment: attachment)
                .privacyShielded()
        }
        .overlay(alignment: .bottom) {
            if let message = toastMessage {
                Text(message)
                    .font(.footnote)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.bottom, 24)
            }
        }
        .onDisappear {
            isPasswordRevealed = false
        }
    }

    private func copy(_ text: String, message: String) {
        Clipboard.copy(text)
        toastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            if toastMessage == message {
                toastMessage = nil
            }
        }
    }
}

/// Full-screen image on a white background (keeps QR codes easy to scan).
private struct AttachmentViewer: View {
    let attachment: Attachment
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.white.ignoresSafeArea()
            if let image = UIImage(data: attachment.data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.largeTitle)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .gray)
                    .padding()
            }
            .accessibilityLabel("Đóng")
        }
    }
}
