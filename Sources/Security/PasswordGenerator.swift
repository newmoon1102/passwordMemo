import Foundation

/// Generates passwords with the system CSPRNG.
/// `Int.random(in:using:)` uses rejection sampling, so there is no modulo bias.
enum PasswordGenerator {
    static let uppercase: [Character] = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    static let lowercase: [Character] = Array("abcdefghijklmnopqrstuvwxyz")
    static let digits: [Character] = Array("0123456789")
    static let symbols: [Character] = Array("!@#$%^&*()-_=+[]{};:,.?/~")

    static func generate(
        length: Int,
        useUppercase: Bool,
        useLowercase: Bool,
        useDigits: Bool,
        useSymbols: Bool
    ) -> String {
        var sets: [[Character]] = []
        if useUppercase { sets.append(uppercase) }
        if useLowercase { sets.append(lowercase) }
        if useDigits { sets.append(digits) }
        if useSymbols { sets.append(symbols) }
        if sets.isEmpty { sets.append(lowercase) }

        var rng = SystemRandomNumberGenerator()
        let pool: [Character] = sets.flatMap { $0 }
        let targetLength = max(length, sets.count)

        var result: [Character] = []
        // Guarantee at least one character from every selected group.
        for set in sets {
            let index = Int.random(in: 0..<set.count, using: &rng)
            result.append(set[index])
        }
        while result.count < targetLength {
            let index = Int.random(in: 0..<pool.count, using: &rng)
            result.append(pool[index])
        }
        result.shuffle(using: &rng)
        return String(result)
    }
}
