import Foundation

/// A match with the other pet, ready to show in the list.
struct ChatRow: Identifiable, Equatable {
    let match: Match
    let other: Pet?
    var id: String { match.id }
}

@MainActor
final class ChatsViewModel: ObservableObject {
    @Published private(set) var rows: [ChatRow] = []
    @Published private(set) var loading = false
    @Published private(set) var error: String?

    private let chats: ChatRepository
    private let pets: PetRepository
    private var petCache: [String: Pet] = [:]

    init(env: AppEnvironment = .shared) { chats = env.chats; pets = env.pets }

    func load(myPetIds: Set<String>) async {
        loading = rows.isEmpty
        defer { loading = false }
        do {
            let matches = try await chats.myMatches()
            var out: [ChatRow] = []
            for m in matches {
                guard let otherId = m.otherPetId(myPetIds: myPetIds) else { continue }
                if petCache[otherId] == nil { petCache[otherId] = try? await pets.pet(id: otherId) }
                out.append(ChatRow(match: m, other: petCache[otherId]))
            }
            rows = out
            error = nil
        } catch {
            self.error = t("Something went wrong. Please try again.")
        }
    }

    /// Refreshes every few seconds while the list is open.
    func keepFresh(myPetIds: Set<String>) async {
        while !Task.isCancelled {
            await load(myPetIds: myPetIds)
            try? await Task.sleep(nanoseconds: 6_000_000_000)
        }
    }
}

@MainActor
final class ChatViewModel: ObservableObject {
    @Published private(set) var messages: [Message] = []
    @Published private(set) var other: Pet?
    @Published var draft = ""
    @Published private(set) var sending = false
    @Published private(set) var error: String?

    let matchId: String
    private let chats: ChatRepository
    private let pets: PetRepository

    init(matchId: String, env: AppEnvironment = .shared) {
        self.matchId = matchId
        chats = env.chats
        pets = env.pets
    }

    var canSend: Bool { !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && draft.count <= 2000 && !sending }

    func loadOther(myPetIds: Set<String>) async {
        guard other == nil else { return }
        let ids = matchId.split(separator: "_").map(String.init)
        if let id = ids.first(where: { !myPetIds.contains($0) }) ?? ids.last { other = try? await pets.pet(id: id) }
    }

    func refresh() async {
        if let list = try? await chats.messages(matchId: matchId, limit: 100) {
            if list != messages { messages = list; try? await chats.markRead(matchId: matchId) }
        }
    }

    /// Checks for new messages every 3 seconds while the chat is open.
    func keepFresh() async {
        while !Task.isCancelled {
            await refresh()
            try? await Task.sleep(nanoseconds: 3_000_000_000)
        }
    }

    func send(uid: String) async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canSend else { return }
        sending = true
        defer { sending = false }
        do {
            try await chats.send(matchId: matchId, sender: uid, text: text)
            draft = ""
            error = nil
            await refresh()
        } catch {
            self.error = t("Not sent. This chat may be closed or your internet is off.")
        }
    }
}
