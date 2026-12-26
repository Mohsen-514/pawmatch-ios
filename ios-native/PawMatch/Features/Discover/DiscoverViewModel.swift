import Foundation

@MainActor
final class DiscoverViewModel: ObservableObject {
    @Published private(set) var deck: [Pet] = []
    @Published private(set) var loading = false
    @Published private(set) var error: String?
    /// Set when both pets liked each other: shows the "It's a match" screen.
    @Published var newMatch: (pet: Pet, matchId: String)?

    @Published private(set) var filters = DiscoverFilters.none
    @Published private(set) var refreshing = false
    @Published var notice: String?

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
            let more = try await pets.discover(myPetId: mine.id, exclude: seen + deck.map(\.id), limit: 12, filters: filters)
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

    func apply(_ f: DiscoverFilters) async {
        filters = f
        deck = []; seen = []
        await topUp()
    }

    /// Brings back pets my pet passed on (likes and matches stay).
    func refresh() async {
        guard let mine else { return }
        refreshing = true
        defer { refreshing = false }
        let n = (try? await pets.bringBackPassed(myPetId: mine.id)) ?? 0
        seen = []
        await topUp()
        if n == 0 && deck.isEmpty { notice = t("Everyone nearby has been seen. Try again later or change the filters.") }
    }

    /// Reported pets leave the deck (a pass is saved too).
    func reported(_ pet: Pet) async {
        deck.removeAll { $0.id == pet.id }
        seen.append(pet.id)
        if let mine { _ = try? await pets.swipe(owner: uid, mine: mine, target: pet, liked: false) }
    }

    func distance(to pet: Pet) -> String {
        Format.kmText(Format.km(from: (mine?.lat, mine?.lng), to: (pet.lat, pet.lng)))
    }
}
