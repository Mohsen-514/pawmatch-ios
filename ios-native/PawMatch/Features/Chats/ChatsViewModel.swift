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

    @Published private(set) var extending: String?
    @Published var alert: String?

    init(env: AppEnvironment = .shared) { chats = env.chats; pets = env.pets }

    /// New matches nobody wrote in yet, and conversations.
    var queue: [ChatRow] { rows.filter { $0.match.lastSender == nil } }
    var conversations: [ChatRow] { rows.filter { $0.match.lastSender != nil } }

    func extend(_ id: String, myPetIds: Set<String>) async {
        extending = id
        defer { extending = nil }
        do { try await chats.extend(matchId: id); await load(myPetIds: myPetIds) }
        catch { alert = t("Not extended") }
    }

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

    @Published private(set) var match: Match?
    @Published private(set) var loaded = false
    @Published private(set) var closed = false

    let matchId: String
    private let chats: ChatRepository
    private let pets: PetRepository
    private let photos: PhotoUploader

    init(matchId: String, env: AppEnvironment = .shared) {
        self.matchId = matchId
        chats = env.chats
        pets = env.pets
        photos = env.photos
    }

    /// When the other owner last read this chat ("Seen").
    func seenAt(uid: String) -> Double {
        guard let m = match, let other = m.ownerIds.first(where: { $0 != uid }) else { return 0 }
        return m.readAt[other] ?? 0
    }
    func lastMine(uid: String) -> Message? { messages.last { $0.senderId == uid } }

    func loadMatch() async { match = (try? await chats.myMatches())?.first { $0.id == matchId } ?? match }

    func sendOpener(_ text: String, uid: String) async {
        draft = text
        await send(uid: uid)
    }

    func sendPhoto(_ data: Data, uid: String) async {
        guard let jpeg = ImageTools.preparedJPEG(from: data, aspect: nil) else { return }
        sending = true
        defer { sending = false }
        do {
            let url = try await photos.upload(jpeg: jpeg)
            try await chats.sendImage(matchId: matchId, sender: uid, image: url)
            error = nil
            await refresh()
        } catch { self.error = t("Not sent. This chat may be closed or your internet is off.") }
    }

    func unmatch() async { try? await chats.close(matchId: matchId); closed = true }

    /// Report from a chat also closes the match, so the reported person can't keep messaging.
    func report(reason: String, uid: String) async {
        if let p = other { try? await pets.report(reporter: uid, petId: p.id, reason: reason) }
        await unmatch()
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
        loaded = true
        await loadMatch()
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
