import Foundation
import Supabase

/// The one Supabase client of the app.
final class SupabaseService {
    static let shared = SupabaseService()
    let client = SupabaseClient(supabaseURL: Config.supabaseURL, supabaseKey: Config.supabaseKey)
}

// MARK: - Auth

final class SupabaseAuthRepository: AuthRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    func userChanges() -> AsyncStream<AuthUser?> {
        let client = s.client
        return AsyncStream { continuation in
            let task = Task {
                for await change in client.auth.authStateChanges {
                    let user = change.session.map { AuthUser(id: $0.user.id.uuidString.lowercased(), email: $0.user.email) }
                    continuation.yield(user)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func signIn(email: String, password: String) async throws {
        _ = try await s.client.auth.signIn(email: email.trimmingCharacters(in: .whitespaces).lowercased(), password: password)
    }

    func signUp(email: String, password: String) async throws {
        _ = try await s.client.auth.signUp(email: email.trimmingCharacters(in: .whitespaces).lowercased(), password: password)
    }

    func signOut() async throws { try await s.client.auth.signOut() }

    /// Deletes the account and its data on the server (store rules), then signs out.
    func deleteAccount() async throws {
        try await s.client.rpc("delete_my_account").execute()
        try? await s.client.auth.signOut()
    }
}

// MARK: - My profile

private struct BasicsRow: Encodable { let id: String; let name: String; let city: String }
private struct AccountRow: Encodable {
    let id: String; let name: String; let accountType: String
    enum CodingKeys: String, CodingKey { case id, name; case accountType = "account_type" }
}
private struct DeviceParams: Encodable { let p: String; let v: String }

final class SupabaseProfileRepository: ProfileRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    func myProfile(uid: String) async throws -> UserProfile? {
        let rows: [UserProfile] = try await s.client.from("profiles").select().eq("id", value: uid).limit(1).execute().value
        return rows.first
    }

    func saveBasics(uid: String, name: String, city: String) async throws {
        try await s.client.from("profiles").upsert(BasicsRow(id: uid, name: name, city: city)).execute()
    }

    func setAccountType(uid: String, name: String, type: String) async throws {
        try await s.client.from("profiles").upsert(AccountRow(id: uid, name: name, accountType: type)).execute()
    }

    func reportDevice(version: String) async throws {
        let v = String(version.filter { $0.isNumber || $0 == "." }.prefix(20))
        guard !v.isEmpty else { return }
        try await s.client.rpc("report_device", params: DeviceParams(p: "ios", v: v)).execute()
    }
}

// MARK: - Pets, Discover, swipes

private struct DiscoverParams: Encodable {
    let myPet: String
    let exclude: [String]
    let lim: Int
    var wantSpecies: String? = nil
    var wantGender: String? = nil
    var wantLook: String? = nil
    var maxKm: Int? = nil
    enum CodingKeys: String, CodingKey {
        case exclude, lim
        case myPet = "my_pet", wantSpecies = "want_species", wantGender = "want_gender", wantLook = "want_look", maxKm = "max_km"
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(myPet, forKey: .myPet); try c.encode(exclude, forKey: .exclude); try c.encode(lim, forKey: .lim)
        try c.encode(wantSpecies, forKey: .wantSpecies); try c.encode(wantGender, forKey: .wantGender)
        try c.encode(wantLook, forKey: .wantLook); try c.encode(maxKm, forKey: .maxKm)
    }
}
private struct MyPetParam: Encodable {
    let myPet: String
    enum CodingKeys: String, CodingKey { case myPet = "my_pet" }
}
private struct SwipeRow: Encodable {
    let swiperPet: String, targetPet: String, swiperOwner: String, targetOwner: String, liked: Bool, at: Double
    enum CodingKeys: String, CodingKey {
        case liked, at
        case swiperPet = "swiper_pet", targetPet = "target_pet", swiperOwner = "swiper_owner", targetOwner = "target_owner"
    }
}
private struct IdRow: Decodable { let id: String }
private struct PetReportRow: Encodable {
    let reporterId: String, petId: String, reason: String
    enum CodingKeys: String, CodingKey { case reason; case reporterId = "reporter_id", petId = "pet_id" }
}

private struct PhotosUpdate: Encodable { let photo: String?; let photos: [String] }

final class SupabasePetRepository: PetRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    func myPets(owner: String) async throws -> [Pet] {
        try await s.client.from("pets").select().eq("owner_id", value: owner).order("created_at").execute().value
    }

    func pet(id: String) async throws -> Pet? {
        let rows: [Pet] = try await s.client.from("pets").select().eq("id", value: id).limit(1).execute().value
        return rows.first
    }

    func discover(myPetId: String, exclude: [String], limit: Int) async throws -> [Pet] {
        try await discover(myPetId: myPetId, exclude: exclude, limit: limit, filters: .none)
    }

    func discover(myPetId: String, exclude: [String], limit: Int, filters f: DiscoverFilters) async throws -> [Pet] {
        let p = DiscoverParams(myPet: myPetId, exclude: exclude, lim: limit, wantSpecies: f.species.isEmpty ? nil : f.species,
                               wantGender: f.gender.isEmpty ? nil : f.gender, wantLook: f.look.isEmpty ? nil : f.look, maxKm: f.km > 0 ? f.km : nil)
        return try await s.client.rpc("discover_pets2", params: p).execute().value
    }

    func bringBackPassed(myPetId: String) async throws -> Int {
        try await s.client.rpc("reset_passes", params: MyPetParam(myPet: myPetId)).execute().value
    }

    func swipe(owner: String, mine: Pet, target: Pet, liked: Bool) async throws -> String? {
        let row = SwipeRow(swiperPet: mine.id, targetPet: target.id, swiperOwner: owner, targetOwner: target.ownerId, liked: liked, at: Format.nowMs())
        try await s.client.from("swipes").upsert(row, onConflict: "swiper_pet,target_pet").execute()
        guard liked else { return nil }
        // The database makes the match when both liked; its id is "<smaller pet id>_<bigger pet id>".
        let id = mine.id < target.id ? "\(mine.id)_\(target.id)" : "\(target.id)_\(mine.id)"
        let rows: [IdRow] = try await s.client.from("matches").select("id").eq("id", value: id).limit(1).execute().value
        return rows.first?.id
    }

    func likedYouCount(myPetId: String) async throws -> Int {
        try await s.client.rpc("liked_you_count", params: MyPetParam(myPet: myPetId)).execute().value
    }

    func likedYou(myPetId: String) async throws -> [Pet] {
        try await s.client.rpc("liked_you", params: MyPetParam(myPet: myPetId)).execute().value
    }

    func create(_ pet: NewPet) async throws -> String {
        let rows: [IdRow] = try await s.client.from("pets").insert(pet).select("id").execute().value
        guard let id = rows.first?.id else { throw AppError.message("Pet not saved") }
        return id
    }

    func report(reporter: String, petId: String, reason: String) async throws {
        try await s.client.from("reports").insert(PetReportRow(reporterId: reporter, petId: petId, reason: reason)).execute()
    }

    func setPhotos(petId: String, photo: String?, photos: [String]) async throws {
        try await s.client.from("pets").update(PhotosUpdate(photo: photo, photos: Array(photos.prefix(5)))).eq("id", value: petId).execute()
    }

    func delete(petId: String) async throws { try await s.client.from("pets").delete().eq("id", value: petId).execute() }

    func update(petId: String, _ pet: NewPet) async throws { try await s.client.from("pets").update(pet).eq("id", value: petId).execute() }
}

// MARK: - Chats

private struct MessageRow: Encodable {
    let matchId: String, senderId: String, text: String?, at: Double
    var image: String? = nil
    enum CodingKeys: String, CodingKey { case text, at, image; case matchId = "match_id", senderId = "sender_id" }
}
private struct MatchParam: Encodable { let match: String }

final class SupabaseChatRepository: ChatRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    /// The database only returns my own matches (row level security).
    func myMatches() async throws -> [Match] {
        let rows: [Match] = try await s.client.from("matches").select().order("last_at", ascending: false).limit(200).execute().value
        return rows.filter { $0.status == nil && !$0.isExpired }
    }

    func messages(matchId: String, limit: Int) async throws -> [Message] {
        let rows: [Message] = try await s.client.from("messages").select().eq("match_id", value: matchId)
            .order("at", ascending: false).limit(limit).execute().value
        return rows.reversed()
    }

    func send(matchId: String, sender: String, text: String) async throws {
        try await s.client.from("messages").insert(MessageRow(matchId: matchId, senderId: sender, text: text, at: Format.nowMs())).execute()
    }

    func sendImage(matchId: String, sender: String, image: String) async throws {
        try await s.client.from("messages").insert(MessageRow(matchId: matchId, senderId: sender, text: nil, at: Format.nowMs(), image: image)).execute()
    }

    func extend(matchId: String) async throws { try await s.client.rpc("extend_match", params: MatchParam(match: matchId)).execute() }

    func markRead(matchId: String) async throws {
        try await s.client.rpc("mark_read", params: MatchParam(match: matchId)).execute()
    }

    func close(matchId: String) async throws {
        try await s.client.rpc("close_match", params: MatchParam(match: matchId)).execute()
    }
}

// MARK: - Owner profiles

private struct OwnerParam: Encodable { let owner: String }
private struct OtherParam: Encodable { let other: String }
private struct SaveOwnerParams: Encodable {
    let pName: String, pCity: String, pBio: String, pExperience: String, pPhoto: String?, pVisibility: String
    enum CodingKeys: String, CodingKey {
        case pName = "p_name", pCity = "p_city", pBio = "p_bio", pExperience = "p_experience", pPhoto = "p_photo", pVisibility = "p_visibility"
    }
}
private struct UserReportRow: Encodable {
    let reporterId: String, reportedUser: String, reason: String
    enum CodingKeys: String, CodingKey { case reason; case reporterId = "reporter_id", reportedUser = "reported_user" }
}

final class SupabaseOwnerRepository: OwnerRepository {
    private let s: SupabaseService
    init(_ s: SupabaseService) { self.s = s }

    /// nil when they have no profile, hid it, it's "after a match" and we have none, or one blocked the other.
    func ownerProfile(id: String) async throws -> OwnerProfile? {
        try await s.client.rpc("owner_profile", params: OwnerParam(owner: id)).execute().value
    }

    func save(_ i: OwnerProfileInput) async throws {
        let p = SaveOwnerParams(pName: i.name.trimmingCharacters(in: .whitespacesAndNewlines), pCity: i.city.trimmingCharacters(in: .whitespacesAndNewlines),
                                pBio: i.bio.trimmingCharacters(in: .whitespacesAndNewlines), pExperience: i.experience.trimmingCharacters(in: .whitespacesAndNewlines),
                                pPhoto: i.photo, pVisibility: i.visibility.rawValue)
        try await s.client.rpc("save_owner_profile", params: p).execute()
    }

    func block(userId: String) async throws {
        try await s.client.rpc("block_user", params: OtherParam(other: userId)).execute()
    }

    func report(reporter: String, userId: String, reason: String) async throws {
        try await s.client.from("reports").insert(UserReportRow(reporterId: reporter, reportedUser: userId, reason: reason)).execute()
    }
}

// MARK: - Photos (Cloudinary free plan)

final class CloudinaryUploader: PhotoUploader {
    func upload(jpeg: Data) async throws -> String {
        let boundary = "pawmatch-\(UUID().uuidString)"
        var body = Data()
        func field(_ name: String, _ value: String) {
            body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".data(using: .utf8)!)
        }
        field("upload_preset", Config.cloudinaryPreset)
        body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"pet.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(jpeg)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        var req = URLRequest(url: URL(string: "https://api.cloudinary.com/v1_1/\(Config.cloudinaryCloud)/image/upload")!)
        req.httpMethod = "POST"
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        let (data, response) = try await URLSession.shared.upload(for: req, from: body)
        struct Reply: Decodable { let secure_url: String? }
        let reply = try? JSONDecoder().decode(Reply.self, from: data)
        guard (response as? HTTPURLResponse)?.statusCode == 200, let url = reply?.secure_url else {
            throw AppError.message("Photo not uploaded. Check your internet and try again.")
        }
        // f_auto,q_auto,w_720: smallest format and quality for each phone, card size (saves free bandwidth).
        return url.replacingOccurrences(of: "/upload/", with: "/upload/f_auto,q_auto,w_720/")
    }
}
