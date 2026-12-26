import Foundation

enum Format {
    static func age(_ years: Int) -> String {
        if years == 0 { return t("Under 1 year") }
        if years == 1 { return t("1 year") }
        return t("{n} years", ["n": String(years)])
    }

    /// Distance between two approximate places (about 1 km), or nil.
    static func km(from a: (Double?, Double?), to b: (Double?, Double?)) -> Double? {
        guard let la = a.0, let lo = a.1, let lb = b.0, let lob = b.1 else { return nil }
        let r = { (d: Double) in d * .pi / 180 }
        let h = pow(sin(r(lb - la) / 2), 2) + cos(r(la)) * cos(r(lb)) * pow(sin(r(lob - lo) / 2), 2)
        return 6371 * 2 * asin(sqrt(h))
    }

    static func kmText(_ km: Double?) -> String {
        guard let km else { return "" }
        return km < 1 ? "< 1 km" : "\(Int(km.rounded())) km"
    }

    /// Milliseconds since 1970 (the database's time format) to a short time or date.
    static func time(_ ms: Double) -> String {
        let d = Date(timeIntervalSince1970: ms / 1000)
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.shared.code)
        f.dateFormat = Calendar.current.isDateInToday(d) ? "HH:mm" : "d MMM"
        return f.string(from: d)
    }

    /// Date like "26 Dec 2026".
    static func date(_ ms: Double) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.shared.isRTL ? "ar_EG" : "en_GB")
        f.dateFormat = "d MMM yyyy"
        return f.string(from: Date(timeIntervalSince1970: ms / 1000))
    }

    static func nowMs() -> Double { (Date().timeIntervalSince1970 * 1000).rounded() }
}
