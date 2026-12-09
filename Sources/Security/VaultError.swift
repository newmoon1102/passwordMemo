import Foundation

enum VaultError: LocalizedError, Equatable {
    case keyMissing
    case keyInvalid
    case keychain(OSStatus)
    case randomFailed
    case encryptFailed
    case readFailed
    case writeFailed
    case corruptFile
    case notLoaded

    var errorDescription: String? {
        switch self {
        case .keyMissing:
            return "Không tìm thấy khoá giải mã trong Keychain (có thể mật mã thiết bị đã bị gỡ, hoặc dữ liệu được khôi phục sang máy khác). Dữ liệu cũ không thể giải mã."
        case .keyInvalid:
            return "Khoá giải mã trong Keychain không hợp lệ."
        case .keychain(let status):
            return "Lỗi Keychain (mã \(status)). Hãy chắc chắn thiết bị đã đặt mật mã."
        case .randomFailed:
            return "Không thể tạo khoá ngẫu nhiên an toàn."
        case .encryptFailed:
            return "Không thể mã hoá dữ liệu."
        case .readFailed:
            return "Không thể đọc tệp dữ liệu."
        case .writeFailed:
            return "Không thể ghi tệp dữ liệu."
        case .corruptFile:
            return "Tệp dữ liệu bị hỏng hoặc không giải mã được. Dữ liệu chưa bị xoá."
        case .notLoaded:
            return "Kho dữ liệu chưa được mở."
        }
    }

    /// Errors where the user may choose to move the unreadable file aside and start a new vault.
    var allowsReset: Bool {
        switch self {
        case .keyMissing, .keyInvalid, .corruptFile:
            return true
        default:
            return false
        }
    }
}
