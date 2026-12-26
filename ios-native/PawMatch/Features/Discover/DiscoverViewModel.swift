import Foundation

@MainActor
final class DiscoverViewModel: ObservableObject {
    @Published private(set) var deck: [Pet] = []
    @Published private(set) var loading = false
    @Published private(set) var error: String?
    /// Set when both pets liked each other: shows the "It's a match" screen.
    @Published var newMatch: (pet: Pet, matchId: String)?

    private let pets: PetRepository
    private var seen: [String] = []
    private var uid = ""
    private var mine: Pet?

    init(pets: PetRepository = AppEnvironment.shared.pets) { self.pets = pets }

    var top: Pet? { deck.first }

    /// Loads cards for my active pet (again when the active pet changes).
    func start(uid: String, mine: Pet?) async {
        guard let mine else { return }
        if self.mine?.id != mine.id { deck = []; seen = [] }
        self.uid = uid
        self.mine = mine
        if deck.count < 3 { await topUp() }
    }

    func topUp() async {
        guard let mine, !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let more = try await pets.discover(myPetId: mine.id, exclude: seen + deck.map(\.id), limit: 12)
                .filter { $0.ownerId != uid && !deck.map(\.id).contains($0.id) }
            deck += more
            error = nil
        } catch {
            self.error = t("Something went wrong. Please try again.")
        }
    }

    /// Like (true) or pass (false) on the top card.
    func decide(_ like: Bool) async {
        guard let mine, let pet = deck.first else { return }
        deck.removeFirst()
        seen.append(pet.id)
        var failed = false
        do {
            if let matchId = try await pets.swipe(owner: uid, mine: mine, target: pet, liked: like) {
                newMatch = (pet, matchId)
            }
        } catch {
            // Put the card back so the choice is not lost.
            deck.insert(pet, at: 0)
            seen.removeAll { $0 == pet.id }
            failed = true
        }
        if deck.count < 3 { await topUp() }
        // Set after loading more cards, so the message is not cleared by a successful top-up.
        if failed { error = t("Not saved") + ". " + t("Check your internet and try again.") }
    }

    /// Brings back pets my pet passed on (likes and matches stay).
    func refresh() async {
        guard let mine else { return }
        _ = try? await pets.bringBackPassed(myPetId: mine.id)
        seen = []
        await topUp()
    }

    func distance(to pet: Pet) -> String {
        Format.kmText(Format.km(from: (mine?.lat, mine?.lng), to: (pet.lat, pet.lng)))
    }
}
