import Foundation
import CryptoKit
import Security

/// Encrypts the whole vault with AES-256-GCM and stores it in Application Support.
/// The key never leaves the Keychain except transiently in memory.
final class CryptoStore {
    private static let keyByteCount = 32 // 256-bit
    private static let currentVersion = 1

    private let directoryURL: URL
    private let fileURL: URL

    init() {
        directoryURL = URL.applicationSupportDirectory.appendingPathComponent("Vault", isDirectory: true)
        fileURL = directoryURL.appendingPathComponent("vault.sealed", isDirectory: false)
    }

    private var vaultFileExists: Bool {
        FileManager.default.fileExists(atPath: fileURL.path)
    }

    // MARK: - Load / save

    /// Returns an empty list only when no vault file exists yet (first launch).
    /// A missing key or an unreadable file is reported as an error, never silently wiped.
    func load() throws -> [Credential] {
        guard vaultFileExists else {
            return []
        }
        let key = try loadKey(createIfMissing: false)

        let sealedData: Data
        do {
            sealedData = try Data(contentsOf: fileURL)
        } catch {
            throw VaultError.readFailed
        }

        var plain: Data
        do {
            let box = try AES.GCM.SealedBox(combined: sealedData)
            plain = try AES.GCM.open(box, using: key)
        } catch {
            throw VaultError.corruptFile
        }
        defer { plain.resetBytes(in: 0..<plain.count) }

        do {
            let vault = try JSONDecoder().decode(VaultFile.self, from: plain)
            return vault.credentials
        } catch {
            throw VaultError.corruptFile
        }
    }

    func save(_ credentials: [Credential]) throws {
        // Only create a new key when there is no existing file that an old key could belong to.
        let key = try loadKey(createIfMissing: !vaultFileExists)

        var plain: Data
        do {
            plain = try JSONEncoder().encode(VaultFile(version: Self.currentVersion, credentials: credentials))
        } catch {
            throw VaultError.encryptFailed
        }
        defer { plain.resetBytes(in: 0..<plain.count) }

        let combined: Data
        do {
            let sealed = try AES.GCM.seal(plain, using: key)
            guard let data = sealed.combined else {
                throw VaultError.encryptFailed
            }
            combined = data
        } catch {
            throw VaultError.encryptFailed
        }

        try ensureDirectory()
        do {
            try combined.write(to: fileURL, options: [.atomic, .completeFileProtection])
        } catch {
            throw VaultError.writeFailed
        }
        // Atomic writes replace the file, so the backup exclusion must be set again each time.
        try excludeFromBackup(fileURL)
    }

    /// Moves an unreadable vault file aside (it is kept, still encrypted) so a new vault can be started.
    func quarantineVaultFile() throws {
        if let existing = try? KeychainHelper.readKey(), existing.count != Self.keyByteCount {
            try KeychainHelper.deleteKey()
        }
        guard vaultFileExists else {
            return
        }
        let stamp = Int(Date().timeIntervalSince1970)
        let destination = directoryURL.appendingPathComponent("vault-unreadable-\(stamp).sealed", isDirectory: false)
        do {
            try FileManager.default.moveItem(at: fileURL, to: destination)
            try excludeFromBackup(destination)
        } catch {
            throw VaultError.writeFailed
        }
    }

    // MARK: - Key management

    private func loadKey(createIfMissing: Bool) throws -> SymmetricKey {
        if var data = try KeychainHelper.readKey() {
            defer { data.resetBytes(in: 0..<data.count) }
            guard data.count == Self.keyByteCount else {
                throw VaultError.keyInvalid
            }
            return SymmetricKey(data: data)
        }
        guard createIfMissing else {
            throw VaultError.keyMissing
        }
        var keyData = try Self.randomBytes(count: Self.keyByteCount)
        defer { keyData.resetBytes(in: 0..<keyData.count) }
        try KeychainHelper.addKey(keyData)
        return SymmetricKey(data: keyData)
    }

    private static func randomBytes(count: Int) throws -> Data {
        var bytes = [UInt8](repeating: 0, count: count)
        let status = SecRandomCopyBytes(kSecRandomDefault, count, &bytes)
        guard status == errSecSuccess else {
            throw VaultError.randomFailed
        }
        let data = Data(bytes)
        for index in bytes.indices {
            bytes[index] = 0
        }
        return data
    }

    // MARK: - File helpers

    private func ensureDirectory() throws {
        do {
            try FileManager.default.createDirectory(
                at: directoryURL,
                withIntermediateDirectories: true,
                attributes: [FileAttributeKey.protectionKey: FileProtectionType.complete]
            )
        } catch {
            throw VaultError.writeFailed
        }
        try excludeFromBackup(directoryURL)
    }

    private func excludeFromBackup(_ url: URL) throws {
        var target = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        do {
            try target.setResourceValues(values)
        } catch {
            throw VaultError.writeFailed
        }
    }
}
