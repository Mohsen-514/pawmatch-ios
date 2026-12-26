import Foundation

/// Who can see my owner profile. Default: only people I have a match with.
enum OwnerVisibility: String, Codable, CaseIterable, Identifiable {
    case all, match, none
    var id: String { rawValue }
    var title: String {
        switch self { case .all: return "Everyone"; case .match: return "Only after a match"; case .none: return "Nobody" }
    }
    var subtitle: String {
        switch self {
        case .all: return "Anyone who opens your pet's profile"
        case .match: return "Best for most people"
        case .none: return "Your profile is fully hidden"
        }
    }
}

/// My own account row (table `profiles`, readable only by me).
struct UserProfile: Decodable, Equatable {
    let id: String
    let name: String
    let city: String
    let tier: String
    let tierUntil: Double?
    let bio: String
    let experience: String
    let photo: String?
    let ownerVisibility: OwnerVisibility
    let ownerOn: Bool
    let verified: Bool
    /// 1.6.2: "provider" = signed up to list a business (no pet needed)
    let accountType: String

    var isProvider: Bool { accountType == "provider" }

    /// Gold or Premium that has not ended.
    var isGold: Bool { tier != "silver" && (tierUntil ?? 0) > Format.nowMs() }

    enum CodingKeys: String, CodingKey {
        case id, name, city, tier, bio, experience, photo
        case tierUntil = "tier_until", ownerVisibility = "owner_visibility", ownerOn = "owner_profile_on", verified = "phone_verified", accountType = "account_type"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        city = try c.decodeIfPresent(String.self, forKey: .city) ?? ""
        tier = try c.decodeIfPresent(String.self, forKey: .tier) ?? "silver"
        tierUntil = c.flexibleDouble(.tierUntil)
        bio = try c.decodeIfPresent(String.self, forKey: .bio) ?? ""
        experience = try c.decodeIfPresent(String.self, forKey: .experience) ?? ""
        photo = Validation.safePhoto(try c.decodeIfPresent(String.self, forKey: .photo))
        ownerVisibility = (try? c.decodeIfPresent(OwnerVisibility.self, forKey: .ownerVisibility)) ?? .match
        ownerOn = (try? c.decodeIfPresent(Bool.self, forKey: .ownerOn)) ?? false
        verified = (try? c.decodeIfPresent(Bool.self, forKey: .verified)) ?? false
        accountType = (try? c.decodeIfPresent(String.self, forKey: .accountType)) == "provider" ? "provider" : "owner"
    }

    init(id: String, name: String, city: String = "", ownerOn: Bool = false, accountType: String = "owner") {
        self.id = id; self.name = name; self.city = city; tier = "silver"; tierUntil = nil; bio = ""; experience = ""
        photo = nil; ownerVisibility = .match; self.ownerOn = ownerOn; verified = false; self.accountType = accountType
    }
}

/// Another person's owner profile, as the server allows me to see it (owner_profile()).
struct OwnerProfile: Decodable, Identifiable, Equatable {
    struct PetLite: Decodable, Identifiable, Equatable {
        let id: String
        let name: String
        let species: String
        let breed: String
        let age: Int
        let photo: String?

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = try c.decode(String.self, forKey: .id)
            name = try c.decode(String.self, forKey: .name)
            species = try c.decodeIfPresent(String.self, forKey: .species) ?? "Other"
            breed = try c.decodeIfPresent(String.self, forKey: .breed) ?? ""
            age = try c.decodeIfPresent(Int.self, forKey: .age) ?? 0
            photo = Validation.safePhoto(try c.decodeIfPresent(String.self, forKey: .photo))
        }
        enum CodingKeys: String, CodingKey { case id, name, species, breed, age, photo }
    }

    let id: String
    let name: String
    let city: String
    let bio: String
    let experience: String
    let photo: String?
    let verified: Bool
    let joined: Double
    let on: Bool
    /// An open chat between us, if any (then "Send a message" works).
    let match: String?
    let pets: [PetLite]

    enum CodingKeys: String, CodingKey { case id, name, city, bio, experience, photo, verified, joined, on, match, pets }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        city = try c.decodeIfPresent(String.self, forKey: .city) ?? ""
        bio = try c.decodeIfPresent(String.self, forKey: .bio) ?? ""
        experience = try c.decodeIfPresent(String.self, forKey: .experience) ?? ""
        photo = Validation.safePhoto(try c.decodeIfPresent(String.self, forKey: .photo))
        verified = (try? c.decodeIfPresent(Bool.self, forKey: .verified)) ?? false
        joined = c.flexibleDouble(.joined) ?? 0
        on = (try? c.decodeIfPresent(Bool.self, forKey: .on)) ?? false
        match = try c.decodeIfPresent(String.self, forKey: .match)
        pets = (try? c.decodeIfPresent([PetLite].self, forKey: .pets)) ?? []
    }
}

/// What I save on my owner profile.
struct OwnerProfileInput: Equatable {
    var name: String
    var city: String
    var bio: String
    var experience: String
    var photo: String?
    var visibility: OwnerVisibility
}
