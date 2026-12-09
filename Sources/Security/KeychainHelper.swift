import Foundation
import Security

/// Stores the 256-bit vault key as a generic password item.
/// - Accessible only when the device is unlocked AND a passcode is set.
/// - ThisDeviceOnly: never migrates to backups or other devices.
/// - Not synchronizable: never goes to iCloud Keychain.
enum KeychainHelper {
    private static let service = "com.example.PasswordMemo.vault-key"
    private static let account = "vault-key-v1"

    private static func baseQuery() -> [String: Any] {
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrSynchronizable as String: false
        ]
    }

    /// Returns nil when no key has been stored yet.
    static func readKey() throws -> Data? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw VaultError.keychain(status)
        }
        guard let data = result as? Data else {
            throw VaultError.keyInvalid
        }
        return data
    }

    static func addKey(_ key: Data) throws {
        var attributes = baseQuery()
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly
        attributes[kSecValueData as String] = key

        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw VaultError.keychain(status)
        }
    }

    static func deleteKey() throws {
        let status = SecItemDelete(baseQuery() as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw VaultError.keychain(status)
        }
    }
}
