import UIKit
import UniformTypeIdentifiers

enum Clipboard {
    static let expirySeconds: TimeInterval = 60

    /// Copies text that stays on this device (no Universal Clipboard / Handoff)
    /// and is removed from the pasteboard automatically after 60 seconds.
    static func copy(_ text: String) {
        let expiry = Date().addingTimeInterval(expirySeconds)
        UIPasteboard.general.setItems(
            [[UTType.plainText.identifier: text]],
            options: [
                .localOnly: true,
                .expirationDate: expiry
            ]
        )
    }
}
