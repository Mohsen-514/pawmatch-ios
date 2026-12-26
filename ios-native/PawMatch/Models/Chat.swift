import Foundation

/// Two pets that liked each other (table `matches`).
struct Match: Identifiable, Hashable, Decodable {
    let id: String
    let petIds: [String]
    let ownerIds: [String]
    let lastText: String?
    let lastAt: Double
    let lastSender: String?
    let readAt: [String: Double]
    let status: String?
    let expiresAt: Double?
    let createdAt: Double
    let extended: Bool

    /// Nobody wrote within the time limit.
    var isExpired: Bool { lastSender == nil && (expiresAt.map { $0 <= Format.nowMs() } ?? false) }

    func otherPetId(myPetIds: Set<String>) -> String? { petIds.first { !myPetIds.contains($0) } ?? petIds.last }

    /// Time left to say hi (24 hours when there is no limit).
    var msLeft: Double { expiresAt.map { max(0, $0 - Format.nowMs()) } ?? 86_400_000 }

    func isUnread(for uid: String) -> Bool {
        guard let sender = lastSender, sender != uid else { return false }
        return (readAt[uid] ?? 0) < lastAt
    }

    enum CodingKeys: String, CodingKey {
        case id, status
        case petIds = "pet_ids", ownerIds = "owner_ids", lastText = "last_text", lastAt = "last_at"
        case lastSender = "last_sender", readAt = "read_at", expiresAt = "expires_at", createdAt = "created_at", extended
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        petIds = try c.decode([String].self, forKey: .petIds)
        ownerIds = try c.decode([String].self, forKey: .ownerIds)
        lastText = try c.decodeIfPresent(String.self, forKey: .lastText)
        lastAt = c.flexibleDouble(.lastAt) ?? 0
        lastSender = try c.decodeIfPresent(String.self, forKey: .lastSender)
        readAt = (try? c.decodeIfPresent([String: Double].self, forKey: .readAt)) ?? [:]
        status = try c.decodeIfPresent(String.self, forKey: .status)
        expiresAt = c.flexibleDouble(.expiresAt)
        createdAt = c.flexibleDouble(.createdAt) ?? lastAt
        extended = (try? c.decodeIfPresent(Bool.self, forKey: .extended)) ?? false
    }

    init(id: String, petIds: [String], ownerIds: [String], lastText: String? = nil, lastAt: Double = 0, lastSender: String? = nil) {
        self.id = id; self.petIds = petIds; self.ownerIds = ownerIds; self.lastText = lastText; self.lastAt = lastAt
        self.lastSender = lastSender; readAt = [:]; status = nil; expiresAt = nil; createdAt = lastAt; extended = false
    }
}

/// One chat message (table `messages`).
struct Message: Identifiable, Hashable, Decodable {
    let id: String
    let matchId: String
    let senderId: String
    let text: String?
    let image: String?
    let at: Double

    enum CodingKeys: String, CodingKey {
        case id, text, image, at
        case matchId = "match_id", senderId = "sender_id"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        matchId = try c.decode(String.self, forKey: .matchId)
        senderId = try c.decode(String.self, forKey: .senderId)
        text = try c.decodeIfPresent(String.self, forKey: .text)
        image = Validation.safePhoto(try c.decodeIfPresent(String.self, forKey: .image))
        at = c.flexibleDouble(.at) ?? 0
    }

    init(id: String, matchId: String, senderId: String, text: String?, at: Double) {
        self.id = id; self.matchId = matchId; self.senderId = senderId; self.text = text; image = nil; self.at = at
    }
}
