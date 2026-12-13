import Foundation
import UIKit

/// One saved account. Only ever kept in memory while the app is unlocked,
/// and only written to disk inside the AES-GCM sealed vault file.
struct Credential: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var title: String
    var username: String
    var password: String
    var url: String?
    var note: String?
    /// Extra images (e.g. a 2FA QR code). Optional so vaults saved before this field existed still decode.
    var attachments: [Attachment]?
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String = "",
        username: String = "",
        password: String = "",
        url: String? = nil,
        note: String? = nil,
        attachments: [Attachment]? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.username = username
        self.password = password
        self.url = url
        self.note = note
        self.attachments = attachments
        self.updatedAt = updatedAt
    }
}

/// An image attached to a credential. Stored as compressed JPEG bytes inside the sealed vault.
struct Attachment: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var data: Data

    init(id: UUID = UUID(), data: Data) {
        self.id = id
        self.data = data
    }

    static let maxCount = 5
    private static let maxDimension: CGFloat = 1600

    /// Downscales and re-encodes as JPEG to keep the vault small (QR codes stay scannable at this size).
    static func make(from rawData: Data) -> Attachment? {
        guard let image = UIImage(data: rawData) else { return nil }
        let longest = max(image.size.width, image.size.height)
        let scale = longest > maxDimension ? maxDimension / longest : 1
        let target = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            UIColor.white.setFill()
            UIRectFill(CGRect(origin: .zero, size: target))
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        guard let jpeg = resized.jpegData(compressionQuality: 0.85) else { return nil }
        return Attachment(data: jpeg)
    }
}

/// On-disk (plaintext, before sealing) layout of the vault.
struct VaultFile: Codable {
    var version: Int
    var credentials: [Credential]
}
