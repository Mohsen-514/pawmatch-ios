import Foundation

// MVVM: Views talk only to ViewModels; ViewModels talk only to these protocols.
// The real versions use Supabase (SupabaseRepositories.swift); the tests use fakes.

struct AuthUser: Equatable {
    let id: String
    let email: String?
}

protocol AuthRepository: AnyObject {
    /// The signed-in user now and every time it changes (nil = signed out).
    func userChanges() -> AsyncStream<AuthUser?>
    func signIn(email: String, password: String) async throws
    func signUp(email: String, password: String) async throws
    func signOut() async throws
    func deleteAccount() async throws
}

protocol ProfileRepository: AnyObject {
    func myProfile(uid: String) async throws -> UserProfile?
    func saveBasics(uid: String, name: String, city: String) async throws
    func reportDevice(version: String) async throws
    func setAccountType(uid: String, name: String, type: String) async throws
}

extension ProfileRepository {
    func setAccountType(uid: String, name: String, type: String) async throws {}
}

protocol PetRepository: AnyObject {
    func myPets(owner: String) async throws -> [Pet]
    func pet(id: String) async throws -> Pet?
    func discover(myPetId: String, exclude: [String], limit: Int) async throws -> [Pet]
    func bringBackPassed(myPetId: String) async throws -> Int
    /// Saves a like or pass. Returns the match id when both pets liked each other.
    func swipe(owner: String, mine: Pet, target: Pet, liked: Bool) async throws -> String?
    func likedYouCount(myPetId: String) async throws -> Int
    func likedYou(myPetId: String) async throws -> [Pet]
    func create(_ pet: NewPet) async throws -> String
    func report(reporter: String, petId: String, reason: String) async throws
    func setPhotos(petId: String, photo: String?, photos: [String]) async throws
    func delete(petId: String) async throws
    func update(petId: String, _ pet: NewPet) async throws
    func discover(myPetId: String, exclude: [String], limit: Int, filters: DiscoverFilters) async throws -> [Pet]
}

/// Discover filters (empty = any).
struct DiscoverFilters: Equatable {
    var species = ""
    var gender = ""
    var look = ""
    var km = 0
    static let none = DiscoverFilters()
    var count: Int { [!species.isEmpty, !gender.isEmpty, !look.isEmpty, km > 0].filter { $0 }.count }
}

extension PetRepository {
    func setPhotos(petId: String, photo: String?, photos: [String]) async throws {}
    func delete(petId: String) async throws {}
    func update(petId: String, _ pet: NewPet) async throws {}
    func discover(myPetId: String, exclude: [String], limit: Int, filters: DiscoverFilters) async throws -> [Pet] {
        try await discover(myPetId: myPetId, exclude: exclude, limit: limit)
    }
}

protocol ChatRepository: AnyObject {
    func myMatches() async throws -> [Match]
    func messages(matchId: String, limit: Int) async throws -> [Message]
    func send(matchId: String, sender: String, text: String) async throws
    func markRead(matchId: String) async throws
    func close(matchId: String) async throws
    func sendImage(matchId: String, sender: String, image: String) async throws
    func extend(matchId: String) async throws
}

extension ChatRepository {
    func sendImage(matchId: String, sender: String, image: String) async throws {}
    func extend(matchId: String) async throws {}
}

protocol OwnerRepository: AnyObject {
    func ownerProfile(id: String) async throws -> OwnerProfile?
    func save(_ input: OwnerProfileInput) async throws
    func block(userId: String) async throws
    func report(reporter: String, userId: String, reason: String) async throws
}

protocol PhotoUploader: AnyObject {
    /// Uploads a JPEG and returns its small, fast Cloudinary URL.
    func upload(jpeg: Data) async throws -> String
}

/// One place that builds the real services (simple dependency injection).
final class AppEnvironment {
    static let shared = AppEnvironment()

    let auth: AuthRepository
    let profiles: ProfileRepository
    let pets: PetRepository
    let chats: ChatRepository
    let owners: OwnerRepository
    let photos: PhotoUploader

    init(auth: AuthRepository, profiles: ProfileRepository, pets: PetRepository, chats: ChatRepository,
         owners: OwnerRepository, photos: PhotoUploader) {
        self.auth = auth; self.profiles = profiles; self.pets = pets; self.chats = chats; self.owners = owners; self.photos = photos
    }

    private convenience init() {
        let s = SupabaseService.shared
        self.init(auth: SupabaseAuthRepository(s), profiles: SupabaseProfileRepository(s), pets: SupabasePetRepository(s),
                  chats: SupabaseChatRepository(s), owners: SupabaseOwnerRepository(s), photos: CloudinaryUploader())
    }
}

enum AppError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case .message(let m) = self { return m }; return nil }
}
