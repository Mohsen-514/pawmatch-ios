import Foundation

/// Input checks (the database checks the same things again, so these are for friendly messages).
enum Validation {
    static func email(_ s: String) -> String? {
        let v = s.trimmingCharacters(in: .whitespaces)
        let ok = v.range(of: #"^[^@\s]+@[^@\s]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil
        return ok ? nil : "Enter a valid email"
    }

    static func password(_ s: String) -> String? { s.count >= 8 ? nil : "At least 8 characters" }

    /// A real name: 2...max letters, not only numbers or symbols.
    static func name(_ s: String, max: Int) -> String? {
        let v = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if v.count < 2 { return "Too short" }
        if v.count > max { return "Too long" }
        if v.range(of: #"^[0-9\s\p{P}\p{S}]+$"#, options: .regularExpression) != nil { return "Use letters" }
        return nil
    }

    /// Free text with a minimum and maximum length.
    static func text(_ s: String, min: Int, max: Int) -> String? {
        let v = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if v.count < min { return "Too short" }
        if v.count > max { return "Too long" }
        return nil
    }

    /// Phone numbers and e-mails are not allowed in an owner bio (privacy).
    static func hasContactDetails(_ s: String) -> Bool {
        s.range(of: #"(\+?\d[\d\s-]{7,}\d)|(@[A-Za-z0-9-]+\.[A-Za-z])"#, options: .regularExpression) != nil
    }

    /// Only photos from PawMatch's Cloudinary (or small built-in images) are shown: no tracking links.
    static func safePhoto(_ s: String?) -> String? {
        guard let s else { return nil }
        if s.hasPrefix("https://res.cloudinary.com/\(Config.cloudinaryCloud)/") { return s }
        if s.hasPrefix("data:image/jpeg;base64,") || s.hasPrefix("data:image/png;base64,") || s.hasPrefix("data:image/webp;base64,") { return s }
        return nil
    }
}
