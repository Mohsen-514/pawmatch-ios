import Foundation

/// A real clinic or pet-friendly place (Resources/explore.json, the same list as the other app).
struct Directory: Identifiable, Decodable, Hashable {
    enum Kind: String, Decodable { case clinic, park, cafe, beach }
    let id: String
    let name: String
    let kind: Kind
    let area: String
    let address: String
    let phone: String?
    let hours: String
    let is24: Bool
    let lat: Double
    let lng: Double
    let note: String?
    let noteAr: String?
    let homeVisits: Bool
    /// Sample photo for testing only (free licence), not a photo of this place.
    let photo: String?

    enum CodingKeys: String, CodingKey { case id, name, kind, area, address, phone, hours, is24, lat, lng, note, noteAr, homeVisits, photo }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        kind = try c.decode(Kind.self, forKey: .kind)
        area = try c.decodeIfPresent(String.self, forKey: .area) ?? ""
        address = try c.decodeIfPresent(String.self, forKey: .address) ?? ""
        phone = try c.decodeIfPresent(String.self, forKey: .phone)
        hours = try c.decodeIfPresent(String.self, forKey: .hours) ?? ""
        is24 = try c.decodeIfPresent(Bool.self, forKey: .is24) ?? false
        lat = try c.decode(Double.self, forKey: .lat)
        lng = try c.decode(Double.self, forKey: .lng)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        noteAr = try c.decodeIfPresent(String.self, forKey: .noteAr)
        homeVisits = try c.decodeIfPresent(Bool.self, forKey: .homeVisits) ?? false
        photo = try c.decodeIfPresent(String.self, forKey: .photo)
    }

    var icon: String {
        switch kind {
        case .clinic: return homeVisits ? "house" : "cross.case"
        case .park: return "leaf"
        case .cafe: return "cup.and.saucer"
        case .beach: return "sun.max"
        }
    }
    var tag: String {
        switch kind {
        case .park: return "Park · Dog friendly"
        case .cafe: return "Café · Pet friendly"
        case .beach: return "Beach · Pets welcome"
        case .clinic: return "Vet clinic"
        }
    }
}

/// A care and safety guide in English and Arabic (Resources/guides.json).
struct Guide: Identifiable, Decodable {
    struct Section: Decodable, Hashable {
        let heading: String
        let items: [String]
        init(from decoder: Decoder) throws {
            var c = try decoder.unkeyedContainer() // stored as ["Heading", ["item", ...]]
            heading = try c.decode(String.self)
            items = try c.decode([String].self)
        }
    }
    struct Content: Decodable { let title: String; let intro: String; let sections: [Section] }
    let id: String
    let icon: String
    let minutes: Int
    let forWho: String
    let en: Content
    let ar: Content

    func content(arabic: Bool) -> Content { arabic ? ar : en }
    /// Ionicons name → SF Symbol.
    var symbol: String {
        let map = ["medkit-outline": "cross.case", "sunny-outline": "sun.max", "bug-outline": "ant", "shield-checkmark-outline": "checkmark.shield",
                   "warning-outline": "exclamationmark.triangle", "paw-outline": "pawprint", "home-outline": "house", "heart-outline": "heart"]
        return map[icon] ?? "book"
    }
}

/// A sample service provider (Resources/catalog.json), until real providers come from the database.
struct Provider: Identifiable, Decodable, Hashable {
    let id: String
    let cat: String
    let name: String
    let rate: Double
    let rev: Int
    let price: Int
    let unit: String
    let area: String
    let desc: String
    let photo: String?
}

/// All fixed Explore content, read once from the app's files.
final class ExploreContent {
    static let shared = ExploreContent()

    let checked: String
    let clinics: [Directory]
    let places: [Directory]
    let beachRules: [String]
    let allRules: [String]
    let contestThemes: [[String]]
    let guides: [Guide]
    let providers: [Provider]
    let prompts: [String]
    let openers: [String]

    init(bundle: Bundle = .main) {
        struct ExploreFile: Decodable {
            struct Rules: Decodable { let beach: [String]; let all: [String] }
            let checked: String; let clinics: [Directory]; let places: [Directory]; let rules: Rules; let contestThemes: [[String]]
        }
        struct CatalogFile: Decodable { let prompts: [String]; let openers: [String]; let providers: [Provider] }
        func load<T: Decodable>(_ name: String, as type: T.Type) -> T? {
            guard let url = bundle.url(forResource: name, withExtension: "json"), let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(T.self, from: data)
        }
        let e = load("explore", as: ExploreFile.self)
        checked = e?.checked ?? ""
        clinics = e?.clinics ?? []
        places = e?.places ?? []
        beachRules = e?.rules.beach ?? []
        allRules = e?.rules.all ?? []
        contestThemes = e?.contestThemes ?? []
        guides = load("guides", as: [Guide].self) ?? []
        let c = load("catalog", as: CatalogFile.self)
        providers = c?.providers ?? []
        prompts = c?.prompts ?? []
        openers = c?.openers ?? []
    }

    func place(id: String) -> Directory? { (clinics + places).first { $0.id == id } }

    /// Same week number as the server (Cairo, ISO weeks): year * 100 + week.
    static func cairoWeek(_ date: Date = Date()) -> Int {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = TimeZone(identifier: "Africa/Cairo") ?? .current
        let c = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return (c.yearForWeekOfYear ?? 2026) * 100 + (c.weekOfYear ?? 1)
    }

    func contestTheme(week: Int = ExploreContent.cairoWeek(), arabic: Bool) -> String {
        guard !contestThemes.isEmpty else { return "" }
        let pair = contestThemes[week % contestThemes.count]
        return arabic ? (pair.last ?? "") : (pair.first ?? "")
    }
}

// MARK: - Database rows

/// A real business listing (table `businesses`).
struct Business: Identifiable, Decodable, Hashable {
    let id: String
    let ownerId: String
    let name: String
    let type: String
    let area: String
    let address: String
    let phone: String
    let link: String?
    let hours: String?
    let priceFrom: Int?
    let about: String
    let lat: Double?
    let lng: Double?
    let plan: String
    let freeUntil: Double
    let paidUntil: Double?
    let verified: Bool
    /// 1.6.2: set by the PawMatch team; a new listing shows in Explore only after review
    let reviewed: Bool

    var liveUntil: Double { max(freeUntil, paidUntil ?? 0) }
    var isLive: Bool { reviewed && liveUntil > Format.nowMs() }
    static let types = ["Pet shop / market", "Vet clinic", "Grooming", "Training", "Boarding", "Walking", "Pet food and supplies", "Other"]

    enum CodingKeys: String, CodingKey {
        case id, name, type, area, address, phone, link, hours, about, lat, lng, plan, verified, reviewed
        case ownerId = "owner_id", priceFrom = "price_from", freeUntil = "free_until", paidUntil = "paid_until"
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        ownerId = try c.decode(String.self, forKey: .ownerId)
        name = try c.decode(String.self, forKey: .name)
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? "Other"
        area = try c.decodeIfPresent(String.self, forKey: .area) ?? ""
        address = try c.decodeIfPresent(String.self, forKey: .address) ?? ""
        phone = try c.decodeIfPresent(String.self, forKey: .phone) ?? ""
        link = try c.decodeIfPresent(String.self, forKey: .link)
        hours = try c.decodeIfPresent(String.self, forKey: .hours)
        priceFrom = c.flexibleDouble(.priceFrom).map { Int($0) }
        about = try c.decodeIfPresent(String.self, forKey: .about) ?? ""
        lat = c.flexibleDouble(.lat)
        lng = c.flexibleDouble(.lng)
        plan = try c.decodeIfPresent(String.self, forKey: .plan) ?? "trial"
        freeUntil = c.flexibleDouble(.freeUntil) ?? 0
        paidUntil = c.flexibleDouble(.paidUntil)
        verified = (try? c.decodeIfPresent(Bool.self, forKey: .verified)) ?? false
        reviewed = (try? c.decodeIfPresent(Bool.self, forKey: .reviewed)) ?? true
    }
}

/// What a business owner saves.
struct BusinessInput: Encodable, Equatable {
    var name = ""
    var type = "Pet shop / market"
    var area = ""
    var address = ""
    var phone = ""
    var link: String?
    var hours: String?
    var priceFrom: Int?
    var about = ""
    var lat: Double?
    var lng: Double?

    enum CodingKeys: String, CodingKey { case name, type, area, address, phone, link, hours, about, lat, lng; case priceFrom = "price_from" }
}

/// An appointment (table `bookings`).
struct Booking: Identifiable, Decodable, Hashable {
    let id: String
    let providerId: String
    let providerName: String
    let category: String
    let petId: String
    let petName: String
    let day: String
    let time: String
    let location: String
    let price: Int
    let at: Double
    let startsAt: Double?
    let status: String

    var cancelled: Bool { status == "cancelled" }
    var start: Double { startsAt ?? at }

    enum CodingKeys: String, CodingKey {
        case id, category, day, time, location, price, at, status
        case providerId = "provider_id", providerName = "provider_name", petId = "pet_id", petName = "pet_name", startsAt = "starts_at"
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        providerId = try c.decodeIfPresent(String.self, forKey: .providerId) ?? ""
        providerName = try c.decodeIfPresent(String.self, forKey: .providerName) ?? ""
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? ""
        petId = try c.decodeIfPresent(String.self, forKey: .petId) ?? ""
        petName = try c.decodeIfPresent(String.self, forKey: .petName) ?? ""
        day = try c.decodeIfPresent(String.self, forKey: .day) ?? ""
        time = try c.decodeIfPresent(String.self, forKey: .time) ?? ""
        location = try c.decodeIfPresent(String.self, forKey: .location) ?? ""
        price = Int(c.flexibleDouble(.price) ?? 0)
        at = c.flexibleDouble(.at) ?? 0
        startsAt = c.flexibleDouble(.startsAt)
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "booked"
    }
}

struct NewBooking: Encodable {
    let ownerId: String, providerId: String, providerName: String, category: String, petId: String, petName: String
    let day: String, time: String, location: String, price: Int, startsAt: Double
    enum CodingKeys: String, CodingKey {
        case category, day, time, location, price
        case ownerId = "owner_id", providerId = "provider_id", providerName = "provider_name", petId = "pet_id", petName = "pet_name", startsAt = "starts_at"
    }
}

/// A community post (table `posts`).
struct Post: Identifiable, Decodable, Hashable {
    enum Kind: String, Decodable, CaseIterable { case moment, question, contest, sitter, adoption, lost }
    let id: String
    let ownerId: String
    let ownerName: String
    let petId: String
    let petName: String
    var text: String
    let photo: String?
    var likes: [String]
    let at: Double
    let commentCount: Int
    let kind: Kind
    var details: String
    let edited: Bool
    var resolved: Bool
    let petSpecies: String
    let lat: Double?
    let lng: Double?
    let contestWeek: Int?

    enum CodingKeys: String, CodingKey {
        case id, text, photo, likes, at, kind, details, edited, resolved, lat, lng
        case ownerId = "owner_id", ownerName = "owner_name", petId = "pet_id", petName = "pet_name"
        case commentCount = "comment_count", petSpecies = "pet_species", contestWeek = "contest_week"
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        ownerId = try c.decode(String.self, forKey: .ownerId)
        ownerName = try c.decodeIfPresent(String.self, forKey: .ownerName) ?? ""
        petId = try c.decodeIfPresent(String.self, forKey: .petId) ?? ""
        petName = try c.decodeIfPresent(String.self, forKey: .petName) ?? ""
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        photo = Validation.safePhoto(try c.decodeIfPresent(String.self, forKey: .photo))
        likes = (try? c.decodeIfPresent([String].self, forKey: .likes)) ?? []
        at = c.flexibleDouble(.at) ?? 0
        commentCount = Int(c.flexibleDouble(.commentCount) ?? 0)
        kind = (try? c.decodeIfPresent(Kind.self, forKey: .kind)) ?? .moment
        details = try c.decodeIfPresent(String.self, forKey: .details) ?? ""
        edited = (try? c.decodeIfPresent(Bool.self, forKey: .edited)) ?? false
        resolved = (try? c.decodeIfPresent(Bool.self, forKey: .resolved)) ?? false
        petSpecies = try c.decodeIfPresent(String.self, forKey: .petSpecies) ?? ""
        lat = c.flexibleDouble(.lat)
        lng = c.flexibleDouble(.lng)
        contestWeek = c.flexibleDouble(.contestWeek).map { Int($0) }
    }

    init(id: String, ownerId: String, petId: String, text: String, kind: Kind = .moment, at: Double = 0, lat: Double? = nil, lng: Double? = nil, petSpecies: String = "") {
        self.id = id; self.ownerId = ownerId; ownerName = "Mona"; self.petId = petId; petName = "Luna"; self.text = text; photo = nil
        likes = []; self.at = at; commentCount = 0; self.kind = kind; details = ""; edited = false; resolved = false
        self.petSpecies = petSpecies; self.lat = lat; self.lng = lng; contestWeek = nil
    }

    static let kindLabel: [Kind: String] = [.moment: "Moment", .question: "Ask a vet", .contest: "Photo contest", .sitter: "Sitter or walker",
                                             .adoption: "Free adoption", .lost: "Lost pet"]
}

struct NewPost: Encodable {
    let ownerId: String, ownerName: String, petId: String, petName: String, text: String, photo: String?, kind: String, details: String
    enum CodingKeys: String, CodingKey {
        case text, photo, kind, details
        case ownerId = "owner_id", ownerName = "owner_name", petId = "pet_id", petName = "pet_name"
    }
}

/// A comment on a post (table `post_comments`). One level of replies.
struct Comment: Identifiable, Decodable, Hashable {
    let id: String
    let postId: String
    let ownerId: String
    let ownerName: String
    var text: String
    let at: Double
    let parentId: String?
    var likes: [String]
    var edited: Bool
    let isVet: Bool

    enum CodingKeys: String, CodingKey {
        case id, text, at, likes, edited
        case postId = "post_id", ownerId = "owner_id", ownerName = "owner_name", parentId = "parent_id", isVet = "is_vet"
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        postId = try c.decode(String.self, forKey: .postId)
        ownerId = try c.decode(String.self, forKey: .ownerId)
        ownerName = try c.decodeIfPresent(String.self, forKey: .ownerName) ?? ""
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        at = c.flexibleDouble(.at) ?? 0
        parentId = try c.decodeIfPresent(String.self, forKey: .parentId)
        likes = (try? c.decodeIfPresent([String].self, forKey: .likes)) ?? []
        edited = (try? c.decodeIfPresent(Bool.self, forKey: .edited)) ?? false
        isVet = (try? c.decodeIfPresent(Bool.self, forKey: .isVet)) ?? false
    }
}

/// A review with an optional pet photo (table `reviews`).
struct Review: Identifiable, Decodable, Hashable {
    let id: String
    let ownerId: String
    let ownerName: String
    let rating: Int
    let text: String
    let photo: String?
    let booked: Bool
    let at: Double

    enum CodingKeys: String, CodingKey { case id, rating, text, photo, booked, at; case ownerId = "owner_id", ownerName = "owner_name" }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        ownerId = try c.decode(String.self, forKey: .ownerId)
        ownerName = try c.decodeIfPresent(String.self, forKey: .ownerName) ?? ""
        rating = Int(c.flexibleDouble(.rating) ?? 0)
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        photo = Validation.safePhoto(try c.decodeIfPresent(String.self, forKey: .photo))
        booked = (try? c.decodeIfPresent(Bool.self, forKey: .booked)) ?? false
        at = c.flexibleDouble(.at) ?? 0
    }
}

/// "Who's going today" counts (no names).
struct GoingCount: Decodable, Hashable {
    let slot: String
    let species: String
    let n: Int
    enum CodingKeys: String, CodingKey { case slot, species, n }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        slot = try c.decode(String.self, forKey: .slot)
        species = try c.decodeIfPresent(String.self, forKey: .species) ?? "Other"
        n = Int(c.flexibleDouble(.n) ?? 0)
    }
}

/// A Gold / Premium plan (prices as in the other app; payments are demo only).
struct Plan: Identifiable, Hashable {
    let id: String
    let tier: String
    let label: String
    let price: Int
    let days: Int
    var save: String?

    static let all: [Plan] = [
        Plan(id: "m1", tier: "gold", label: "1 month", price: 129, days: 30),
        Plan(id: "m3", tier: "gold", label: "3 months", price: 299, days: 90, save: "Save 23%"),
        Plan(id: "p1", tier: "premium", label: "1 month", price: 249, days: 30),
        Plan(id: "p3", tier: "premium", label: "3 months", price: 599, days: 90, save: "Save 20%"),
    ]
    static let methods = ["Card (demo)", "Mobile wallet (demo)", "Fawry (demo)"]
}

struct Payment: Identifiable, Decodable, Hashable {
    let id: String
    let title: String
    let method: String
    let total: Int
    let status: String
    let at: Double
    enum CodingKeys: String, CodingKey { case id, title, method, total, status, at }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        method = try c.decodeIfPresent(String.self, forKey: .method) ?? ""
        total = Int(c.flexibleDouble(.total) ?? 0)
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? ""
        at = c.flexibleDouble(.at) ?? 0
    }
}
