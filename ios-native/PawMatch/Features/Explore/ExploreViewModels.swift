import Foundation

/// Where am I? The pet's saved approximate place, or the phone's location for this visit only (not saved).
@MainActor
final class OriginStore: ObservableObject {
    @Published private(set) var here: (Double, Double)?
    @Published private(set) var locating = false
    @Published var message: String?

    func origin(pet: Pet?) -> (Double?, Double?)? {
        if let here { return (here.0, here.1) }
        if let lat = pet?.lat, let lng = pet?.lng { return (lat, lng) }
        return nil
    }
    func subtitle(pet: Pet?) -> String {
        if here != nil { return t("Using your current location") }
        if pet?.lat != nil { return t("Using {name}'s area", ["name": pet?.name ?? ""]) }
        return t("Turn on location to sort by distance")
    }

    func locate() async {
        locating = true
        defer { locating = false }
        guard let c = await LocationService.shared.current() else {
            message = t("Turn on location to see shops and clinics near you.")
            return
        }
        guard LocationService.inEgypt(c) else { message = t("PawMatch services are in Egypt for now."); return }
        here = (c.latitude, c.longitude)
    }
}

/// Places saved with the bookmark (kept on this phone).
final class SavedPlaces: ObservableObject {
    static let shared = SavedPlaces()
    private let key = "pawmatch.savedPlaces"
    @Published private(set) var ids: [String]
    init() { ids = UserDefaults.standard.stringArray(forKey: "pawmatch.savedPlaces") ?? [] }
    func toggle(_ id: String) {
        if ids.contains(id) { ids.removeAll { $0 == id } } else { ids.append(id) }
        UserDefaults.standard.set(ids, forKey: key)
    }
    func has(_ id: String) -> Bool { ids.contains(id) }
}

func nearestFirst(_ list: [Directory], origin: (Double?, Double?)?) -> [(Directory, Double?)] {
    list.map { ($0, Format.km(origin, $0.lat, $0.lng)) }.sorted { ($0.1 ?? 1e9) < ($1.1 ?? 1e9) }
}

@MainActor
final class ServicesViewModel: ObservableObject {
    static let categories = ["All", "Vet", "Shops", "Grooming", "Walking", "Training", "Boarding"]
    private static let bizCategory: [String: [String]] = ["Grooming": ["Grooming"], "Vet": ["Vet clinic"], "Walking": ["Walking"], "Training": ["Training"],
                                                           "Boarding": ["Boarding"], "Shops": ["Pet shop / market", "Pet food and supplies"]]
    @Published var category = "All"
    @Published var showAllSamples = false
    @Published private(set) var businesses: [Business] = []
    @Published private(set) var bookings: [Booking] = []

    let content: ExploreContent
    private let env: ExploreEnvironment
    init(env: ExploreEnvironment = .shared) { self.env = env; content = env.content }

    var emergency: Bool { category == "Emergency" }

    func load(uid: String) async {
        businesses = (try? await env.businesses.list()) ?? []
        if !uid.isEmpty { bookings = (try? await env.bookings.mine(uid: uid)) ?? [] }
    }

    /// Real listings: nearest first; Pro and verified first among equals.
    func realListings(origin: (Double?, Double?)?) -> [(Business, Double?)] {
        guard !emergency else { return [] }
        return businesses.filter { category == "All" || (Self.bizCategory[category] ?? []).contains($0.type) }
            .map { ($0, Format.km(origin, $0.lat, $0.lng)) }
            .sorted { a, b in
                let ka = a.1 ?? 1e9, kb = b.1 ?? 1e9
                if ka != kb { return ka < kb }
                if (a.0.plan == "pro") != (b.0.plan == "pro") { return a.0.plan == "pro" }
                return a.0.verified && !b.0.verified
            }
    }
    func clinics(origin: (Double?, Double?)?) -> [(Directory, Double?)] { nearestFirst(content.clinics.filter { !emergency || $0.is24 }, origin: origin) }
    var showClinics: Bool { emergency || category == "All" || category == "Vet" }
    var samples: [Provider] { emergency ? [] : content.providers.filter { category == "All" || $0.cat == category } }
    func nearPlaces(origin: (Double?, Double?)?) -> [(Directory, Double?)] { Array(nearestFirst(content.places, origin: origin).prefix(3)) }
    var nextBooking: Booking? {
        bookings.filter { !$0.cancelled && $0.start >= Format.nowMs() - 3_600_000 }.min { $0.start < $1.start }
    }
}

@MainActor
final class PlacesViewModel: ObservableObject {
    enum Filter: String, CaseIterable { case all, park, cafe, beach, saved }
    @Published var filter: Filter = .all
    @Published private(set) var ratings: [String: (Double, Int)] = [:]
    let content: ExploreContent
    private let env: ExploreEnvironment
    init(env: ExploreEnvironment = .shared) { self.env = env; content = env.content }

    func load() async { ratings = (try? await env.places.reviewSummary(ids: content.places.map(\.id))) ?? [:] }

    func list(saved: SavedPlaces, origin: (Double?, Double?)?) -> [(Directory, Double?)] {
        nearestFirst(content.places.filter {
            switch filter {
            case .all: return true
            case .saved: return saved.has($0.id)
            default: return $0.kind.rawValue == filter.rawValue
            }
        }, origin: origin)
    }
}

@MainActor
final class PlaceViewModel: ObservableObject {
    static let slots = ["08:00", "10:00", "12:00", "15:00", "17:00", "19:00", "21:00"]
    @Published private(set) var going: [GoingCount] = []
    @Published private(set) var mine: (id: String, slot: String)?
    @Published var slot = "17:00"
    @Published private(set) var busy = false
    @Published private(set) var error: String?
    let place: Directory?
    private let env: ExploreEnvironment

    init(id: String, env: ExploreEnvironment = .shared) { self.env = env; place = env.content.place(id: id) }

    var isPlace: Bool { place.map { $0.kind != .clinic } ?? false }
    var total: Int { going.reduce(0) { $0 + $1.n } }
    var bySlot: [(String, [GoingCount])] { Self.slots.map { s in (s, going.filter { $0.slot == s }) }.filter { !$0.1.isEmpty } }

    func load() async {
        guard let place, isPlace else { return }
        going = (try? await env.places.going(placeId: place.id)) ?? []
        mine = (try? await env.places.myCheckIn(placeId: place.id)) ?? nil
    }
    func checkIn(species: String) async {
        guard let place else { return }
        busy = true
        defer { busy = false }
        do { try await env.places.checkIn(placeId: place.id, slot: slot, species: species); await load() }
        catch { self.error = t("Not saved") }
    }
    func cancel() async {
        guard let id = mine?.id else { return }
        try? await env.places.cancelCheckIn(id: id)
        await load()
    }
}

@MainActor
final class ReviewsViewModel: ObservableObject {
    @Published private(set) var list: [Review] = []
    @Published var open = false
    @Published var rating = 5
    @Published var text = ""
    @Published private(set) var photo: String?
    @Published private(set) var busy = false
    @Published private(set) var error: String?
    let targetId: String
    private let env: ExploreEnvironment
    private let photos: PhotoUploader

    init(targetId: String, env: ExploreEnvironment = .shared, photos: PhotoUploader = AppEnvironment.shared.photos) {
        self.targetId = targetId; self.env = env; self.photos = photos
    }

    var average: Double { list.isEmpty ? 0 : Double(list.reduce(0) { $0 + $1.rating }) / Double(list.count) }
    func mine(uid: String) -> Review? { list.first { $0.ownerId == uid } }

    func load() async { list = (try? await env.places.reviews(targetId: targetId)) ?? [] }
    func setPhoto(_ data: Data) async {
        guard let jpeg = ImageTools.preparedJPEG(from: data, aspect: 1) else { return }
        photo = try? await photos.upload(jpeg: jpeg)
    }
    func send() async {
        busy = true
        defer { busy = false }
        do {
            try await env.places.addReview(targetId: targetId, rating: rating, text: text, photo: photo)
            open = false; text = ""; photo = nil; error = nil
            await load()
        } catch { self.error = t("Review not sent") }
    }
    func delete(_ r: Review) async { try? await env.places.deleteReview(id: r.id); await load() }
}

@MainActor
final class ProviderViewModel: ObservableObject {
    static let times = ["09:00", "10:00", "11:30", "13:00", "16:00", "18:00"]
    @Published var dayIndex = 0
    @Published var time = "10:00"
    @Published var location: String
    @Published var petId: String?
    @Published private(set) var busy = false
    @Published private(set) var done = false
    @Published private(set) var reminders = 0
    @Published private(set) var error: String?
    let provider: Provider?
    let days: [Date]
    private let env: ExploreEnvironment

    init(id: String, env: ExploreEnvironment = .shared) {
        self.env = env
        let p = env.content.providers.first { $0.id == id }
        provider = p
        location = p?.area ?? ""
        days = (1...7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: Date()) }
    }

    func dayLabel(_ d: Date, weekdayOnly: Bool = false) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: L10n.shared.isRTL ? "ar_EG" : "en_GB")
        f.dateFormat = weekdayOnly ? "EEE" : "EEE d MMM"
        return f.string(from: d)
    }
    func reset() { done = false; error = nil }

    func confirm(uid: String, pet: Pet?) async {
        guard let p = provider else { return }
        guard let pet else { error = t("Bookings are for a pet. Add one from Profile."); return }
        busy = true
        defer { busy = false }
        let parts = time.split(separator: ":").compactMap { Int($0) }
        var start = Calendar.current.date(bySettingHour: parts.first ?? 10, minute: parts.last ?? 0, second: 0, of: days[dayIndex]) ?? days[dayIndex]
        if start < Date() { start = Date().addingTimeInterval(3600) }
        let day = dayLabel(days[dayIndex])
        let b = NewBooking(ownerId: uid, providerId: p.id, providerName: p.name, category: p.cat, petId: pet.id, petName: pet.name,
                           day: day, time: time, location: location, price: p.price, startsAt: (start.timeIntervalSince1970 * 1000).rounded())
        do {
            let id = try await env.bookings.create(b)
            done = true
            reminders = await Reminders.schedule(bookingId: id, providerName: p.name, petName: pet.name, time: time, startsAt: b.startsAt)
        } catch { self.error = t("Booking failed") }
    }
}

@MainActor
final class BusinessViewModel: ObservableObject {
    enum State: Equatable { case loading, missing, shown(Business) }
    @Published private(set) var state: State = .loading
    private let env: ExploreEnvironment
    init(env: ExploreEnvironment = .shared) { self.env = env }
    func load(id: String) async { state = ((try? await env.businesses.get(id: id)) ?? nil).map { .shown($0) } ?? .missing }
}

// MARK: - Community

@MainActor
final class CommunityViewModel: ObservableObject {
    struct KindInfo { let kind: Post.Kind; let label: String; let icon: String; let hint: String }
    static let kinds: [KindInfo] = [
        KindInfo(kind: .moment, label: "Moment", icon: "camera", hint: "Share a moment with {name}"),
        KindInfo(kind: .question, label: "Ask a vet", icon: "questionmark.circle", hint: "Your question about care, food or health"),
        KindInfo(kind: .contest, label: "Photo contest", icon: "trophy", hint: "A caption for your contest photo"),
        KindInfo(kind: .sitter, label: "Sitter or walker", icon: "figure.walk", hint: "What help do you need? (sitting or walking)"),
        KindInfo(kind: .adoption, label: "Free adoption", icon: "house", hint: "About the pet: age, health, character"),
        KindInfo(kind: .lost, label: "Lost pet", icon: "exclamationmark.circle", hint: "Describe {name}: colour, collar, character"),
    ]
    static let filters = ["All", "Dogs", "Cats", "Questions", "Contest", "Sitters", "Adoption", "Lost"]
    private static let filterKind: [String: Post.Kind] = ["Questions": .question, "Contest": .contest, "Sitters": .sitter, "Adoption": .adoption, "Lost": .lost]

    @Published private(set) var posts: [Post] = []
    @Published private(set) var pets: [String: Pet] = [:]
    @Published var text = ""
    @Published var details = ""
    @Published var kind: Post.Kind = .moment
    @Published private(set) var photo: String?
    @Published private(set) var uploading = false
    @Published var freeOk = false
    @Published var filter = "All"
    @Published var breed = ""
    @Published private(set) var busy = false
    @Published var alert: String?
    @Published var editing: Post?
    @Published var likers: [String]?

    let content: ExploreContent
    private let env: ExploreEnvironment
    private let petsRepo: PetRepository
    private let photos: PhotoUploader

    init(env: ExploreEnvironment = .shared, app: AppEnvironment = .shared) {
        self.env = env; content = env.content; petsRepo = app.pets; photos = app.photos
    }

    var week: Int { ExploreContent.cairoWeek() }
    var kindInfo: KindInfo { Self.kinds.first { $0.kind == kind } ?? Self.kinds[0] }
    var canPost: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || photo != nil }

    func load() async {
        guard let list = try? await env.community.posts(limit: 80) else { return }
        posts = list
        for id in Set(list.map(\.petId)) where pets[id] == nil {
            if let p = try? await petsRepo.pet(id: id) { pets[id] = p }
        }
    }
    func keepFresh() async {
        while !Task.isCancelled {
            await load()
            try? await Task.sleep(nanoseconds: 8_000_000_000)
        }
    }

    /// Lost pets reported in the last 7 days within 5 km of my pet's area (not mine, not found yet).
    func lostNear(uid: String, pet: Pet?) -> [(Post, Double)] {
        posts.filter { $0.kind == .lost && !$0.resolved && $0.ownerId != uid && Format.nowMs() - $0.at < 7 * 86_400_000 }
            .compactMap { p in Format.km((pet?.lat, pet?.lng), p.lat, p.lng).flatMap { $0 <= 5 ? (p, $0) : nil } }
            .sorted { $0.1 < $1.1 }
    }

    var shown: [Post] {
        var list = posts.filter { p in
            let fk = Self.filterKind[filter]
            if let fk, p.kind != fk { return false }
            if fk == .contest && p.contestWeek != week { return false }
            let species = p.petSpecies.isEmpty ? (pets[p.petId]?.species ?? "") : p.petSpecies
            if filter == "Dogs" && species != "Dog" { return false }
            if filter == "Cats" && species != "Cat" { return false }
            let b = breed.trimmingCharacters(in: .whitespaces).lowercased()
            if !b.isEmpty && !(pets[p.petId]?.breed.lowercased().contains(b) ?? false) { return false }
            return true
        }
        if filter == "Contest" { list.sort { $0.likes.count != $1.likes.count ? $0.likes.count > $1.likes.count : $0.at < $1.at } }
        return list
    }

    func setPhoto(_ data: Data) async {
        guard let jpeg = ImageTools.preparedJPEG(from: data, aspect: 1) else { return }
        uploading = true
        defer { uploading = false }
        photo = try? await photos.upload(jpeg: jpeg)
    }

    func post(uid: String, ownerName: String, pet: Pet?) async {
        guard let pet else { alert = t("Posts in the community come from a pet profile. Add one from Profile."); return }
        if kind == .contest && photo == nil { alert = t("Contest posts need a photo."); return }
        if kind == .adoption && !freeOk { alert = t("Tick the box to confirm there is no price."); return }
        if kind == .lost && pet.lat == nil { alert = t("Add your pet's area in Profile so neighbours nearby see the alert."); return }
        guard canPost else { return }
        busy = true
        defer { busy = false }
        do {
            try await env.community.create(NewPost(ownerId: uid, ownerName: ownerName, petId: pet.id, petName: pet.name,
                                                   text: text.trimmingCharacters(in: .whitespacesAndNewlines), photo: photo,
                                                   kind: kind.rawValue, details: details.trimmingCharacters(in: .whitespacesAndNewlines)))
            text = ""; photo = nil; details = ""; kind = .moment; freeOk = false
            await load()
        } catch {
            alert = t("Not posted") + ". " + t("Check your internet and try again.")
        }
    }

    func toggleLike(_ p: Post, uid: String) async {
        let liked = p.likes.contains(uid)
        if let i = posts.firstIndex(where: { $0.id == p.id }) {
            if liked { posts[i].likes.removeAll { $0 == uid } } else { posts[i].likes.append(uid) }
        }
        try? await env.community.toggleLike(id: p.id, liked: liked)
    }
    func showLikers(_ p: Post) async { likers = (try? await env.community.likers(id: p.id)) ?? [] }
    func setResolved(_ p: Post) async { try? await env.community.setResolved(id: p.id, resolved: !p.resolved); await load() }
    func delete(_ p: Post) async {
        posts.removeAll { $0.id == p.id }
        try? await env.community.delete(id: p.id)
    }
    func saveEdit(_ p: Post, text: String, details: String) async {
        let withDetails = p.kind == .sitter || p.kind == .lost
        try? await env.community.edit(id: p.id, text: text.trimmingCharacters(in: .whitespacesAndNewlines),
                                      details: withDetails ? details.trimmingCharacters(in: .whitespacesAndNewlines) : nil)
        editing = nil
        await load()
    }
}

@MainActor
final class PostViewModel: ObservableObject {
    struct Row: Identifiable { let comment: Comment; let depth: Int; var id: String { comment.id } }
    @Published private(set) var post: Post?
    @Published private(set) var comments: [Comment] = []
    @Published var text = ""
    @Published var replyTo: Comment?
    @Published var editing: Comment?
    @Published var editText = ""
    @Published private(set) var busy = false
    @Published var alert: String?
    @Published var likers: [String]?
    let postId: String
    private let env: ExploreEnvironment

    init(postId: String, env: ExploreEnvironment = .shared) { self.postId = postId; self.env = env }

    /// Top-level comments, each followed by its replies.
    var rows: [Row] {
        comments.filter { $0.parentId == nil }.flatMap { c in [Row(comment: c, depth: 0)] + comments.filter { $0.parentId == c.id }.map { Row(comment: $0, depth: 1) } }
    }
    func canDelete(_ c: Comment, uid: String) -> Bool { c.ownerId == uid || post?.ownerId == uid }

    func load() async {
        post = (try? await env.community.post(id: postId)) ?? post
        comments = (try? await env.community.comments(postId: postId)) ?? comments
    }
    func keepFresh() async {
        while !Task.isCancelled { await load(); try? await Task.sleep(nanoseconds: 5_000_000_000) }
    }
    func send() async {
        let v = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty, v.count <= 500 else { return }
        busy = true
        defer { busy = false }
        do { try await env.community.addComment(postId: postId, text: v, parentId: replyTo?.id); text = ""; replyTo = nil; await load() }
        catch { alert = t("Comment not sent") }
    }
    /// Deleted at once on screen (and its replies).
    func delete(_ c: Comment) async {
        let before = comments
        comments.removeAll { $0.id == c.id || $0.parentId == c.id }
        do { try await env.community.deleteComment(id: c.id) } catch { comments = before; alert = t("Not deleted") }
    }
    func like(_ c: Comment, uid: String) async {
        let liked = c.likes.contains(uid)
        if let i = comments.firstIndex(where: { $0.id == c.id }) {
            if liked { comments[i].likes.removeAll { $0 == uid } } else { comments[i].likes.append(uid) }
        }
        try? await env.community.toggleCommentLike(id: c.id, liked: liked)
    }
    func saveEdit() async {
        guard let c = editing else { return }
        let v = editText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty else { return }
        editing = nil
        if let i = comments.firstIndex(where: { $0.id == c.id }) { comments[i].text = v; comments[i].edited = true }
        try? await env.community.editComment(id: c.id, text: v)
    }
    func toggleLike(uid: String) async {
        guard let p = post else { return }
        try? await env.community.toggleLike(id: p.id, liked: p.likes.contains(uid))
        await load()
    }
    func showLikers() async { likers = (try? await env.community.likers(id: postId)) ?? [] }
}
