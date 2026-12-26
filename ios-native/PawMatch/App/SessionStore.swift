import Foundation

/// App-wide state: who is signed in, their account and pets. Screens read it; it reloads after changes.
@MainActor
final class SessionStore: ObservableObject {
    @Published private(set) var user: AuthUser?
    @Published private(set) var profile: UserProfile?
    @Published private(set) var pets: [Pet] = []
    @Published var activePetId: String?
    /// After the first pet: the optional owner profile step.
    @Published var showOwnerIntro = false
    @Published private(set) var ready = false
    @Published private(set) var loadError: String?

    var activePet: Pet? { pets.first { $0.id == activePetId } ?? pets.first }
    var uid: String { user?.id ?? "" }

    private let auth: AuthRepository
    private let profiles: ProfileRepository
    private let petRepo: PetRepository
    private var watcher: Task<Void, Never>?

    init(env: AppEnvironment = .shared) {
        auth = env.auth
        profiles = env.profiles
        petRepo = env.pets
    }

    /// Starts listening for sign-in / sign-out. Call once.
    func start() {
        guard watcher == nil else { return }
        watcher = Task { [weak self] in
            guard let stream = self?.auth.userChanges() else { return }
            for await user in stream {
                guard let self else { return }
                let changed = user?.id != self.user?.id
                self.user = user
                if user == nil { self.profile = nil; self.pets = [] }
                else if changed { await self.reload() }
                self.ready = true
            }
        }
    }

    func reload() async {
        guard let uid = user?.id else { return }
        do {
            async let p = profiles.myProfile(uid: uid)
            async let list = petRepo.myPets(owner: uid)
            profile = try await p
            pets = try await list
            loadError = nil
            try? await profiles.reportDevice(version: Config.appVersion)
        } catch {
            // A failed load must not look like a new user (that would send them to the pet form).
            loadError = t("Something went wrong. Please try again.")
        }
    }

    func signOut() async { try? await auth.signOut() }
    func deleteAccount() async throws { try await auth.deleteAccount() }
}
