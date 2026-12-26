import Foundation
@testable import PawMatch

/// In-memory versions of the repositories, so ViewModels are tested without the internet.
final class FakeAuth: AuthRepository {
    var signedIn: [String] = []
    var signedUp: [String] = []
    var fail = false
    func userChanges() -> AsyncStream<AuthUser?> { AsyncStream { $0.yield(nil); $0.finish() } }
    func signIn(email: String, password: String) async throws {
        if fail { throw AppError.message("Invalid login credentials") }
        signedIn.append(email)
    }
    func signUp(email: String, password: String) async throws { signedUp.append(email) }
    func signOut() async throws {}
    func deleteAccount() async throws {}
}

final class FakeProfiles: ProfileRepository {
    var basics: [(String, String)] = []
    func myProfile(uid: String) async throws -> UserProfile? { nil }
    func saveBasics(uid: String, name: String, city: String) async throws { basics.append((name, city)) }
    func reportDevice(version: String) async throws {}
}

final class FakePets: PetRepository {
    var feed: [Pet] = []
    var swipes: [(String, Bool)] = []
    /// Pet ids that already liked me back (a like on them makes a match).
    var likesMe: Set<String> = []
    var failSwipe = false
    var created: [NewPet] = []

    func myPets(owner: String) async throws -> [Pet] { [] }
    func pet(id: String) async throws -> Pet? { feed.first { $0.id == id } }
    func discover(myPetId: String, exclude: [String], limit: Int) async throws -> [Pet] {
        Array(feed.filter { !exclude.contains($0.id) }.prefix(limit))
    }
    func bringBackPassed(myPetId: String) async throws -> Int { 0 }
    func swipe(owner: String, mine: Pet, target: Pet, liked: Bool) async throws -> String? {
        if failSwipe { throw AppError.message("offline") }
        swipes.append((target.id, liked))
        return liked && likesMe.contains(target.id) ? "\(mine.id)_\(target.id)" : nil
    }
    func likedYouCount(myPetId: String) async throws -> Int { 0 }
    func likedYou(myPetId: String) async throws -> [Pet] { [] }
    func create(_ pet: NewPet) async throws -> String { created.append(pet); return "new" }
    func report(reporter: String, petId: String, reason: String) async throws {}
}

final class FakeChats: ChatRepository {
    var sent: [String] = []
    var stored: [Message] = []
    func myMatches() async throws -> [Match] { [] }
    func messages(matchId: String, limit: Int) async throws -> [Message] { stored }
    func send(matchId: String, sender: String, text: String) async throws {
        sent.append(text)
        stored.append(Message(id: UUID().uuidString, matchId: matchId, senderId: sender, text: text, at: Format.nowMs()))
    }
    func markRead(matchId: String) async throws {}
    func close(matchId: String) async throws {}
}

final class FakeOwners: OwnerRepository {
    var saved: [OwnerProfileInput] = []
    var blocked: [String] = []
    func ownerProfile(id: String) async throws -> OwnerProfile? { nil }
    func save(_ input: OwnerProfileInput) async throws { saved.append(input) }
    func block(userId: String) async throws { blocked.append(userId) }
    func report(reporter: String, userId: String, reason: String) async throws {}
}

final class FakePhotos: PhotoUploader {
    func upload(jpeg: Data) async throws -> String { "https://res.cloudinary.com/xdzhbz0f/image/upload/v1/test.jpg" }
}

func fakeEnv(pets: FakePets = FakePets(), owners: FakeOwners = FakeOwners(), chats: FakeChats = FakeChats(),
             profiles: FakeProfiles = FakeProfiles()) -> AppEnvironment {
    AppEnvironment(auth: FakeAuth(), profiles: profiles, pets: pets, chats: chats, owners: owners, photos: FakePhotos())
}
