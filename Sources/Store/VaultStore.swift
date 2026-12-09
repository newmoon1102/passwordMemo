import Foundation

/// Holds decrypted credentials in memory only while unlocked.
final class VaultStore: ObservableObject {
    enum State: Equatable {
        case locked
        case loaded
        case failed(message: String, canReset: Bool)
    }

    @Published private(set) var credentials: [Credential] = []
    @Published private(set) var state: State = .locked

    private let crypto = CryptoStore()

    func load() {
        do {
            credentials = try crypto.load()
            state = .loaded
        } catch {
            credentials = []
            let canReset = (error as? VaultError)?.allowsReset ?? false
            state = .failed(message: Self.describe(error), canReset: canReset)
        }
    }

    /// Drops all decrypted data from memory (called on lock).
    func clear() {
        credentials = []
        state = .locked
    }

    /// Adds a new credential or replaces the one with the same id. Persists before updating memory.
    func upsert(_ credential: Credential) throws {
        guard state == .loaded else { throw VaultError.notLoaded }
        var item = credential
        item.updatedAt = Date()
        var updated = credentials
        if let index = updated.firstIndex(where: { $0.id == item.id }) {
            updated[index] = item
        } else {
            updated.append(item)
        }
        try crypto.save(updated)
        credentials = updated
    }

    func delete(id: UUID) throws {
        guard state == .loaded else { throw VaultError.notLoaded }
        let updated = credentials.filter { $0.id != id }
        try crypto.save(updated)
        credentials = updated
    }

    /// Only offered after an explicit user confirmation: moves the unreadable file aside and starts empty.
    func resetAfterFailure() {
        do {
            try crypto.quarantineVaultFile()
            load()
        } catch {
            state = .failed(message: Self.describe(error), canReset: false)
        }
    }

    static func describe(_ error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? "Đã xảy ra lỗi không xác định."
    }
}
