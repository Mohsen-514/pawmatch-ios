import Foundation

/// The pet form (first pet, or another pet). One page, the same rules as the database.
@MainActor
final class AddPetViewModel: ObservableObject {
    @Published var ownerName = ""
    @Published var ownerCity = ""
    @Published var name = ""
    @Published var species = "Dog"
    @Published var kind = ""
    @Published var breed = ""
    @Published var age = 1
    @Published var gender = "Female"
    @Published var weight = ""
    @Published var lookingFor = "Playdates"
    @Published var vaccinated = true
    @Published var favActivity = ""
    @Published var favFood = ""
    @Published var tags: Set<String> = []
    @Published var about = ""
    @Published private(set) var photoURL: String?
    @Published private(set) var uploading = false
    @Published private(set) var busy = false
    @Published private(set) var error: String?
    @Published var tried = false

    let needsOwner: Bool
    private let uid: String
    private let pets: PetRepository
    private let profiles: ProfileRepository
    private let photos: PhotoUploader

    init(uid: String, profile: UserProfile?, env: AppEnvironment = .shared) {
        self.uid = uid
        needsOwner = (profile?.name ?? "").isEmpty
        ownerName = profile?.name ?? ""
        ownerCity = profile?.city ?? ""
        pets = env.pets; profiles = env.profiles; photos = env.photos
    }

    var weightKg: Double? { Double(weight.replacingOccurrences(of: ",", with: ".").filter { $0.isNumber || $0 == "." }) }

    /// Field → problem (nil = fine). Shown after the first "Save".
    var errors: [String: String] {
        var e: [String: String] = [:]
        if needsOwner {
            if let x = Validation.name(ownerName, max: 40) { e["owner"] = x }
            if let x = Validation.text(ownerCity, min: 3, max: 60) { e["city"] = x }
        }
        if let x = Validation.name(name, max: 20) { e["name"] = x }
        if species == "Other", let x = Validation.name(kind, max: 24) { e["kind"] = x }
        if let x = Validation.text(breed, min: 3, max: 60) { e["breed"] = x }
        if let x = PetOptions.weightError(species: species, kg: weightKg) { e["weight"] = x }
        if favActivity.isEmpty { e["act"] = "Choose one" }
        if favFood.isEmpty { e["food"] = "Choose one" }
        if tags.isEmpty { e["tags"] = "Pick at least one" }
        if let x = Validation.text(about, min: 15, max: 300) { e["about"] = x }
        if photoURL == nil { e["photo"] = "A clear photo of your pet is required" }
        return e
    }

    func err(_ k: String) -> String? { tried ? errors[k] : nil }

    func toggle(tag: String) { if tags.contains(tag) { tags.remove(tag) } else if tags.count < 12 { tags.insert(tag) } }

    func setPhoto(data: Data) async {
        guard let jpeg = ImageTools.preparedJPEG(from: data) else { error = t("Something went wrong. Please try again."); return }
        uploading = true
        defer { uploading = false }
        do { photoURL = try await photos.upload(jpeg: jpeg); error = nil }
        catch { self.error = t("Photo not uploaded. Check your internet and try again.") }
    }

    /// Saves and returns true when done.
    func save() async -> Bool {
        tried = true
        guard errors.isEmpty, let kg = weightKg, let photo = photoURL else { return false }
        busy = true
        defer { busy = false }
        do {
            let owner = ownerName.trimmingCharacters(in: .whitespacesAndNewlines)
            let city = ownerCity.trimmingCharacters(in: .whitespacesAndNewlines)
            if needsOwner { try await profiles.saveBasics(uid: uid, name: owner, city: city) }
            let pet = NewPet(ownerName: owner, name: name.trimmingCharacters(in: .whitespacesAndNewlines), species: species,
                             kind: species == "Other" ? kind.trimmingCharacters(in: .whitespacesAndNewlines) : nil,
                             breed: breed.trimmingCharacters(in: .whitespacesAndNewlines), age: age, gender: gender,
                             size: PetOptions.size(species: species, kg: kg), weightKg: kg, favActivity: favActivity, favFood: favFood,
                             lookingFor: lookingFor, tags: Array(tags).sorted(), vaccinated: vaccinated,
                             about: about.trimmingCharacters(in: .whitespacesAndNewlines), prompts: [], photo: photo, city: city)
            _ = try await pets.create(pet)
            return true
        } catch {
            self.error = t("Could not save") + ". " + t("Check your internet and try again.")
            return false
        }
    }
}
