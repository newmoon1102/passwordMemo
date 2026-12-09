import SwiftUI

struct CredentialListView: View {
    @EnvironmentObject private var vault: VaultStore

    @State private var searchText = ""
    @State private var showingAdd = false
    @State private var showingSettings = false
    @State private var pendingDelete: Credential?
    @State private var errorMessage: String?

    private var filteredCredentials: [Credential] {
        let sorted = vault.credentials.sorted {
            $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
        }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return sorted }
        return sorted.filter { item in
            item.title.localizedCaseInsensitiveContains(query)
                || item.username.localizedCaseInsensitiveContains(query)
                || (item.url ?? "").localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if vault.credentials.isEmpty {
                    ContentUnavailableView(
                        "Chưa có tài khoản nào",
                        systemImage: "key",
                        description: Text("Nhấn nút + để thêm tài khoản đầu tiên.")
                    )
                } else if filteredCredentials.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    List {
                        ForEach(filteredCredentials) { item in
                            NavigationLink(value: item.id) {
                                CredentialRow(item: item)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button {
                                    pendingDelete = item
                                } label: {
                                    Label("Xoá", systemImage: "trash")
                                }
                                .tint(.red)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Tài khoản")
            .navigationDestination(for: UUID.self) { id in
                CredentialDetailView(credentialID: id)
            }
            .searchable(text: $searchText, prompt: "Tìm theo tên, ID, trang web")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Cài đặt")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Thêm tài khoản")
                }
            }
            .sheet(isPresented: $showingAdd) {
                CredentialFormView(existing: nil)
                    .privacyShielded()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
                    .privacyShielded()
            }
            .alert(
                "Xoá tài khoản này?",
                isPresented: Binding(
                    get: { pendingDelete != nil },
                    set: { if !$0 { pendingDelete = nil } }
                ),
                presenting: pendingDelete
            ) { item in
                Button("Xoá", role: .destructive) {
                    delete(item)
                }
                Button("Huỷ", role: .cancel) { }
            } message: { item in
                Text("“\(item.title)” sẽ bị xoá vĩnh viễn. Thao tác này không thể hoàn tác.")
            }
            .alert(
                "Không thể xoá",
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

    private func delete(_ item: Credential) {
        do {
            try vault.delete(id: item.id)
        } catch {
            errorMessage = VaultStore.describe(error)
        }
        pendingDelete = nil
    }
}

struct CredentialRow: View {
    let item: Credential

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "key.fill")
                .foregroundStyle(.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.headline)
                if !item.username.isEmpty {
                    Text(item.username)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}
