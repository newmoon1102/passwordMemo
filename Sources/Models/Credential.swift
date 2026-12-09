import Foundation

/// One saved account. Only ever kept in memory while the app is unlocked,
/// and only written to disk inside the AES-GCM sealed vault file.
struct Credential: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var title: String
    var username: String
    var password: String
    var url: String?
    var note: String?
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String = "",
        username: String = "",
        password: String = "",
        url: String? = nil,
        note: String? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.username = username
        self.password = password
        self.url = url
        self.note = note
        self.updatedAt = updatedAt
    }
}

/// On-disk (plaintext, before sealing) layout of the vault.
struct VaultFile: Codable {
    var version: Int
    var credentials: [Credential]
}
