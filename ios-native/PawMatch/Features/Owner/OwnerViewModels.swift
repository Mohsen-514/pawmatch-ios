import Foundation

/// Another person's owner profile: message (after a match), report, block.
@MainActor
final class OwnerProfileViewModel: ObservableObject {
    enum State: Equatable { case loading, hidden, shown(OwnerProfile) }
    @Published private(set) var state: State = .loading
    @Published private(set) var blocked = false
    @Published private(set) var reported = false
    @Published private(set) var error: String?

    private let owners: OwnerRepository
    init(owners: OwnerRepository = AppEnvironment.shared.owners) { self.owners = owners }

    func load(id: String) async {
        do { state = (try await owners.ownerProfile(id: id)).map { .shown($0) } ?? .hidden }
        catch { state = .hidden }
    }

    func block(id: String) async {
        do { try await owners.block(userId: id); blocked = true }
        catch { self.error = t("Check your internet and try again.") }
    }

    func report(reporter: String, id: String, reason: String) async {
        do { try await owners.report(reporter: reporter, userId: id, reason: reason); reported = true }
        catch { self.error = t("Check your internet and try again.") }
    }
}

/// Edit my owner profile (optional). Same rules as the server.
@MainActor
final class OwnerEditViewModel: ObservableObject {
    @Published var name: String
    @Published var city: String
    @Published var bio: String
    @Published var experience: String
    @Published var visibility: OwnerVisibility
    @Published private(set) var photo: String?
    @Published private(set) var uploading = false
    @Published private(set) var busy = false
    @Published private(set) var error: String?
    @Published var tried = false
    let verified: Bool

    private let owners: OwnerRepository
    private let photos: PhotoUploader

    init(profile: UserProfile?, env: AppEnvironment = .shared) {
        name = profile?.name ?? ""
        city = profile?.city ?? ""
        bio = profile?.bio ?? ""
        experience = profile?.experience ?? ""
        visibility = profile?.ownerVisibility ?? .match
        photo = profile?.photo
        verified = profile?.verified ?? false
        owners = env.owners
        photos = env.photos
    }

    var errors: [String: String] {
        var e: [String: String] = [:]
        if let x = Validation.name(name, max: 40) { e["name"] = x }
        if !city.trimmingCharacters(in: .whitespaces).isEmpty, let x = Validation.text(city, min: 3, max: 60) { e["city"] = x }
        if bio.count > 300 { e["bio"] = "Too long" }
        if experience.count > 60 { e["exp"] = "Too long" }
        if Validation.hasContactDetails(bio) || Validation.hasContactDetails(experience) {
            e["bio"] = "Please remove phone numbers and e-mails. People talk inside PawMatch."
        }
        return e
    }
    func err(_ k: String) -> String? { tried ? errors[k] : nil }

    func setPhoto(data: Data) async {
        guard let jpeg = ImageTools.preparedJPEG(from: data, aspect: 1) else { return }
        uploading = true
        defer { uploading = false }
        do { photo = try await photos.upload(jpeg: jpeg) } catch { self.error = t("Photo not uploaded. Check your internet and try again.") }
    }

    func removePhoto() { photo = nil }

    func save() async -> Bool {
        tried = true
        guard errors.isEmpty else { return false }
        busy = true
        defer { busy = false }
        do {
            try await owners.save(OwnerProfileInput(name: name, city: city, bio: bio, experience: experience, photo: photo, visibility: visibility))
            return true
        } catch {
            let m = String(describing: error)
            self.error = m.contains("owner_no_contacts") ? t("Please remove phone numbers and e-mails. People talk inside PawMatch.")
                : t("Check your internet and try again.")
            return false
        }
    }
}
