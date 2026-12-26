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
    @Published var prompts: [Prompt] = []
    @Published var lat: Double?
    @Published var lng: Double?
    @Published private(set) var locating = false

    let needsOwner: Bool
    let editing: Pet?
    private let uid: String
    private let pets: PetRepository
    private let profiles: ProfileRepository
    private let photos: PhotoUploader

    init(uid: String, profile: UserProfile?, env: AppEnvironment = .shared) {
        self.uid = uid
        editing = nil
        needsOwner = (profile?.name ?? "").isEmpty
        ownerName = profile?.name ?? ""
        ownerCity = profile?.city ?? ""
        pets = env.pets; profiles = env.profiles; photos = env.photos
    }

    /// Edit an existing pet (all fields filled in).
    init(pet: Pet, uid: String, profile: UserProfile?, env: AppEnvironment = .shared) {
        self.uid = uid
        editing = pet
        needsOwner = false
        ownerName = profile?.name ?? pet.ownerName
        ownerCity = profile?.city ?? pet.city
        pets = env.pets; profiles = env.profiles; photos = env.photos
        name = pet.name; species = pet.species; kind = pet.kind ?? ""; breed = pet.breed; age = pet.age; gender = pet.gender
        weight = pet.weightKg.map { $0.truncatingRemainder(dividingBy: 1) == 0 ? String(Int($0)) : String($0) } ?? ""
        lookingFor = pet.lookingFor; vaccinated = pet.vaccinated; favActivity = pet.favActivity ?? ""; favFood = pet.favFood ?? ""
        tags = Set(pet.tags); about = pet.about; photoURL = pet.photo; prompts = pet.prompts; lat = pet.lat; lng = pet.lng
    }

    /// Keeps only favourites that fit the new kind of animal.
    func pickSpecies(_ s: String) {
        species = s
        if !favActivity.isEmpty && !PetOptions.activities(for: s).contains(favActivity) { favActivity = "" }
        if !favFood.isEmpty && !PetOptions.foods(for: s).contains(favFood) { favFood = "" }
    }

    static let promptChoices = ExploreContent.shared.prompts

    func setPrompt(_ i: Int, q: String? = nil, a: String? = nil) {
        while prompts.count <= i { prompts.append(Prompt(q: Self.promptChoices.first { q0 in !prompts.contains { $0.q == q0 } } ?? "", a: "")) }
        prompts[i] = Prompt(q: q ?? prompts[i].q, a: String((a ?? prompts[i].a).prefix(80)))
    }

    /// Approximate area only (rounded), from the phone, for "near you".
    func useLocation() async {
        locating = true
        defer { locating = false }
        guard let c = await LocationService.shared.current() else { error = t("Turn on location to see shops and clinics near you."); return }
        guard LocationService.inEgypt(c) else { error = t("PawMatch services are in Egypt for now."); return }
        lat = (c.latitude * 100).rounded() / 100; lng = (c.longitude * 100).rounded() / 100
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
        if prompts.contains(where: { !$0.a.isEmpty && Validation.hasContactDetails($0.a) }) { e["prompts"] = "No phone numbers or links" }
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
            var pet = NewPet(ownerName: owner, name: name.trimmingCharacters(in: .whitespacesAndNewlines), species: species,
                             kind: species == "Other" ? kind.trimmingCharacters(in: .whitespacesAndNewlines) : nil,
                             breed: breed.trimmingCharacters(in: .whitespacesAndNewlines), age: age, gender: gender,
                             size: PetOptions.size(species: species, kg: kg), weightKg: kg, favActivity: favActivity, favFood: favFood,
                             lookingFor: lookingFor, tags: Array(tags).sorted(), vaccinated: vaccinated,
                             about: about.trimmingCharacters(in: .whitespacesAndNewlines),
                             prompts: prompts.filter { !$0.q.isEmpty && !$0.a.trimmingCharacters(in: .whitespaces).isEmpty }.prefix(2).map { $0 },
                             photo: photo, city: city)
            pet.lat = lat; pet.lng = lng
            if let editing { try await pets.update(petId: editing.id, pet) } else { _ = try await pets.create(pet) }
            return true
        } catch {
            self.error = t("Could not save") + ". " + t("Check your internet and try again.")
            return false
        }
    }
}
