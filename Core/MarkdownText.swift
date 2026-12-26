import Foundation

enum MarkdownText {
    /// Au-delà, le fichier est montré en texte brut, tronqué.
    static let rawTextLimit = 2_000_000

    static func decode(_ data: Data) -> String {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]),
           let text = String(data: data, encoding: .utf16) {
            return text
        }
        let text = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .windowsCP1252)
            ?? String(decoding: data, as: UTF8.self)
        return text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
    }

    /// Lit au plus `rawTextLimit` octets ; `truncated` si le fichier est plus long.
    static func read(_ url: URL) throws -> (text: String, truncated: Bool) {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: rawTextLimit + 1) ?? Data()
        guard data.count > rawTextLimit else { return (decode(data), false) }
        // Ne pas couper un caractère UTF-8 en deux.
        var end = rawTextLimit
        while end > 0, data[end] & 0xC0 == 0x80 { end -= 1 }
        return (decode(data.prefix(end)), true)
    }
}
