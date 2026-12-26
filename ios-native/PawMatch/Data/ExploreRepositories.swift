import Foundation
import Supabase

// Explore, community, bookings, businesses and plans: protocols + Supabase versions.

protocol CommunityRepository: AnyObject {
    func posts(limit: Int) async throws -> [Post]
    func post(id: String) async throws -> Post?
    func create(_ p: NewPost) async throws
    func edit(id: String, text: String, details: String?) async throws
    func setResolved(id: String, resolved: Bool) async throws
    func delete(id: String) async throws
    func toggleLike(id: String, liked: Bool) async throws
    func likers(id: String) async throws -> [String]
    func comments(postId: String) async throws -> [Comment]
    func addComment(postId: String, text: String, parentId: String?) async throws
    func editComment(id: String, text: String) async throws
    func deleteComment(id: String) async throws
    func toggleCommentLike(id: String, liked: Bool) async throws
}

protocol PlacesRepository: AnyObject {
    func going(placeId: String) async throws -> [GoingCount]
    func myCheckIn(placeId: String) async throws -> (id: String, slot: String)?
    func checkIn(placeId: String, slot: String, species: String) async throws
    func cancelCheckIn(id: String) async throws
    func reviews(targetId: String) async throws -> [Review]
    func addReview(targetId: String, rating: Int, text: String, photo: String?) async throws
    func deleteReview(id: String) async throws
    /// Average stars and count per place, from real PawMatch reviews only.
    func reviewSummary(ids: [String]) async throws -> [String: (Double, Int)]
}

protocol BookingRepository: AnyObject {
    func create(_ b: NewBooking) async throws -> String
    func mine(uid: String) async throws -> [Booking]
    func cancel(id: String) async throws
}

protocol BusinessRepository: AnyObject {
    func list() async throws -> [Business]
    func get(id: String) async throws -> Business?
    func mine(uid: String) async throws -> Business?
    func save(uid: String, _ b: BusinessInput, id: String?) async throws
    func delete(id: String) async throws
    func demoPurchase(plan: String, method: String) async throws -> Payment
}

protocol PlansRepository: AnyObject {
    func demoPurchase(planId: String, method: String) async throws -> Payment
    func payments() async throws -> [Payment]
}

// MARK: - Supabase versions

private struct PostParam: Encodable { let post: String }
private struct LikeParams: Encodable { let post: String; let liked: Bool }
private struct CommentLikeParams: Encodable { let comment: String; let liked: Bool }
private struct NameRow: Decodable { let name: String }
private struct TextUpdate: Encodable { let text: String }
private struct TextDetailsUpdate: Encodable { let text: String; let details: String }
private struct ResolvedUpdate: Encodable { let resolved: Bool }
private struct NewComment: Encodable {
    let postId: String, text: String, parentId: String?
    enum CodingKeys: String, CodingKey { case text; case postId = "post_id", parentId = "parent_id" }
}

final class SupabaseCommunityRepository: CommunityRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    func posts(limit: Int) async throws -> [Post] {
        try await s.client.from("posts").select().order("at", ascending: false).limit(limit).execute().value
    }
    func post(id: String) async throws -> Post? {
        let rows: [Post] = try await s.client.from("posts").select().eq("id", value: id).limit(1).execute().value
        return rows.first
    }
    func create(_ p: NewPost) async throws { try await s.client.from("posts").insert(p).execute() }
    func edit(id: String, text: String, details: String?) async throws {
        if let details { try await s.client.from("posts").update(TextDetailsUpdate(text: text, details: details)).eq("id", value: id).execute() }
        else { try await s.client.from("posts").update(TextUpdate(text: text)).eq("id", value: id).execute() }
    }
    func setResolved(id: String, resolved: Bool) async throws {
        try await s.client.from("posts").update(ResolvedUpdate(resolved: resolved)).eq("id", value: id).execute()
    }
    func delete(id: String) async throws { try await s.client.from("posts").delete().eq("id", value: id).execute() }
    func toggleLike(id: String, liked: Bool) async throws { try await s.client.rpc("toggle_like", params: LikeParams(post: id, liked: liked)).execute() }
    func likers(id: String) async throws -> [String] {
        let rows: [NameRow] = try await s.client.rpc("post_likers", params: PostParam(post: id)).execute().value
        return rows.map(\.name)
    }
    func comments(postId: String) async throws -> [Comment] {
        try await s.client.from("post_comments").select().eq("post_id", value: postId).order("at").limit(200).execute().value
    }
    /// The server fills in my name and the time.
    func addComment(postId: String, text: String, parentId: String?) async throws {
        try await s.client.from("post_comments").insert(NewComment(postId: postId, text: text.trimmingCharacters(in: .whitespacesAndNewlines), parentId: parentId)).execute()
    }
    func editComment(id: String, text: String) async throws {
        try await s.client.from("post_comments").update(TextUpdate(text: text.trimmingCharacters(in: .whitespacesAndNewlines))).eq("id", value: id).execute()
    }
    func deleteComment(id: String) async throws { try await s.client.from("post_comments").delete().eq("id", value: id).execute() }
    func toggleCommentLike(id: String, liked: Bool) async throws {
        try await s.client.rpc("toggle_comment_like", params: CommentLikeParams(comment: id, liked: liked)).execute()
    }
}

private struct PlaceParam: Encodable { let place: String }
private struct CheckInRow: Decodable { let id: String; let slot: String }
private struct NewCheckIn: Encodable {
    let placeId: String, slot: String, species: String
    enum CodingKeys: String, CodingKey { case slot, species; case placeId = "place_id" }
}
private struct NewReview: Encodable {
    let targetId: String, rating: Int, text: String, photo: String?
    enum CodingKeys: String, CodingKey { case rating, text, photo; case targetId = "target_id" }
}
private struct RatingRow: Decodable {
    let targetId: String; let rating: Double
    enum CodingKeys: String, CodingKey { case rating; case targetId = "target_id" }
}

final class SupabasePlacesRepository: PlacesRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    func going(placeId: String) async throws -> [GoingCount] {
        try await s.client.rpc("place_going", params: PlaceParam(place: placeId)).execute().value
    }
    func myCheckIn(placeId: String) async throws -> (id: String, slot: String)? {
        let today = Self.cairoDay()
        let rows: [CheckInRow] = try await s.client.from("place_checkins").select("id, slot").eq("place_id", value: placeId)
            .eq("day", value: today).limit(1).execute().value
        return rows.first.map { ($0.id, $0.slot) }
    }
    func checkIn(placeId: String, slot: String, species: String) async throws {
        try await s.client.from("place_checkins").insert(NewCheckIn(placeId: placeId, slot: slot, species: species)).execute()
    }
    func cancelCheckIn(id: String) async throws { try await s.client.from("place_checkins").delete().eq("id", value: id).execute() }
    func reviews(targetId: String) async throws -> [Review] {
        try await s.client.from("reviews").select().eq("target_id", value: targetId).order("at", ascending: false).limit(50).execute().value
    }
    func addReview(targetId: String, rating: Int, text: String, photo: String?) async throws {
        try await s.client.from("reviews").insert(NewReview(targetId: targetId, rating: rating, text: text.trimmingCharacters(in: .whitespacesAndNewlines), photo: photo)).execute()
    }
    func deleteReview(id: String) async throws { try await s.client.from("reviews").delete().eq("id", value: id).execute() }
    func reviewSummary(ids: [String]) async throws -> [String: (Double, Int)] {
        let rows: [RatingRow] = try await s.client.from("reviews").select("target_id, rating").in("target_id", values: ids).limit(1000).execute().value
        var sums: [String: (Double, Int)] = [:]
        for r in rows { let c = sums[r.targetId] ?? (0, 0); sums[r.targetId] = (c.0 + r.rating, c.1 + 1) }
        return sums.mapValues { ($0.0 / Double($0.1), $0.1) }
    }

    /// Today's date in Cairo, as the server stores it (yyyy-MM-dd).
    static func cairoDay(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Africa/Cairo")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

private struct StatusUpdate: Encodable { let status: String }
private struct IdOnly: Decodable { let id: String }

final class SupabaseBookingRepository: BookingRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    func create(_ b: NewBooking) async throws -> String {
        let rows: [IdOnly] = try await s.client.from("bookings").insert(b).select("id").execute().value
        guard let id = rows.first?.id else { throw AppError.message("Booking failed") }
        return id
    }
    func mine(uid: String) async throws -> [Booking] {
        try await s.client.from("bookings").select().eq("owner_id", value: uid).order("at", ascending: false).execute().value
    }
    func cancel(id: String) async throws {
        try await s.client.from("bookings").update(StatusUpdate(status: "cancelled")).eq("id", value: id).execute()
    }
}

private struct PlanParams: Encodable { let plan: String; let method: String }

final class SupabaseBusinessRepository: BusinessRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    /// Live listings (the server hides ones whose free period or plan has ended).
    func list() async throws -> [Business] {
        let rows: [Business] = try await s.client.from("businesses").select().order("verified", ascending: false)
            .order("created_at", ascending: false).limit(100).execute().value
        return rows.filter { $0.liveUntil > Format.nowMs() }
    }
    func get(id: String) async throws -> Business? {
        let rows: [Business] = try await s.client.from("businesses").select().eq("id", value: id).limit(1).execute().value
        return rows.first
    }
    func mine(uid: String) async throws -> Business? {
        let rows: [Business] = try await s.client.from("businesses").select().eq("owner_id", value: uid).limit(1).execute().value
        return rows.first
    }
    func save(uid: String, _ b: BusinessInput, id: String?) async throws {
        if let id { try await s.client.from("businesses").update(b).eq("id", value: id).eq("owner_id", value: uid).execute() }
        else { try await s.client.from("businesses").insert(b).execute() }
    }
    func delete(id: String) async throws { try await s.client.from("businesses").delete().eq("id", value: id).execute() }
    func demoPurchase(plan: String, method: String) async throws -> Payment {
        try await s.client.rpc("business_demo_purchase", params: PlanParams(plan: plan, method: method)).execute().value
    }
}

final class SupabasePlansRepository: PlansRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }
    func demoPurchase(planId: String, method: String) async throws -> Payment {
        try await s.client.rpc("demo_purchase", params: PlanParams(plan: planId, method: method)).execute().value
    }
    func payments() async throws -> [Payment] {
        try await s.client.from("payments").select().order("at", ascending: false).execute().value
    }
}

/// Explore services, made once (same pattern as AppEnvironment).
final class ExploreEnvironment {
    static let shared = ExploreEnvironment()
    let community: CommunityRepository
    let places: PlacesRepository
    let bookings: BookingRepository
    let businesses: BusinessRepository
    let plans: PlansRepository
    let content: ExploreContent

    init(community: CommunityRepository, places: PlacesRepository, bookings: BookingRepository, businesses: BusinessRepository,
         plans: PlansRepository, content: ExploreContent = .shared) {
        self.community = community; self.places = places; self.bookings = bookings; self.businesses = businesses; self.plans = plans; self.content = content
    }
    private convenience init() {
        let s = SupabaseService.shared
        self.init(community: SupabaseCommunityRepository(s), places: SupabasePlacesRepository(s), bookings: SupabaseBookingRepository(s),
                  businesses: SupabaseBusinessRepository(s), plans: SupabasePlansRepository(s))
    }
}
