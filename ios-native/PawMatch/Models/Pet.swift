import Foundation

struct Prompt: Codable, Hashable {
    let q: String
    let a: String
}

/// A pet profile (table `pets`).
struct Pet: Identifiable, Hashable, Decodable {
    let id: String
    let ownerId: String
    let ownerName: String
    let name: String
    let species: String
    let kind: String?
    let breed: String
    let age: Int
    let gender: String
    let size: String?
    let weightKg: Double?
    let favActivity: String?
    let favFood: String?
    let lat: Double?
    let lng: Double?
    let lookingFor: String
    let tags: [String]
    let vaccinated: Bool
    let about: String
    let prompts: [Prompt]
    let photo: String?
    let photos: [String]
    let city: String
    let createdAt: Double

    /// Main photo first, then up to 5 extra photos.
    var allPhotos: [String] { ([photo].compactMap { $0 } + photos).prefix(6).map { $0 } }
    var speciesText: String { species == "Other" ? (kind ?? t("Other")) : t(species) }

    enum CodingKeys: String, CodingKey {
        case id, name, species, kind, breed, age, gender, size, lat, lng, tags, vaccinated, about, prompts, photo, photos, city
        case ownerId = "owner_id", ownerName = "owner_name", weightKg = "weight_kg", favActivity = "fav_activity"
        case favFood = "fav_food", lookingFor = "looking_for", createdAt = "created_at"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        ownerId = try c.decode(String.self, forKey: .ownerId)
        ownerName = try c.decodeIfPresent(String.self, forKey: .ownerName) ?? ""
        name = try c.decode(String.self, forKey: .name)
        species = try c.decodeIfPresent(String.self, forKey: .species) ?? "Other"
        kind = try c.decodeIfPresent(String.self, forKey: .kind)
        breed = try c.decodeIfPresent(String.self, forKey: .breed) ?? ""
        age = try c.decodeIfPresent(Int.self, forKey: .age) ?? 0
        gender = try c.decodeIfPresent(String.self, forKey: .gender) ?? "Female"
        size = try c.decodeIfPresent(String.self, forKey: .size)
        weightKg = c.flexibleDouble(.weightKg)
        favActivity = try c.decodeIfPresent(String.self, forKey: .favActivity)
        favFood = try c.decodeIfPresent(String.self, forKey: .favFood)
        lat = c.flexibleDouble(.lat)
        lng = c.flexibleDouble(.lng)
        lookingFor = try c.decodeIfPresent(String.self, forKey: .lookingFor) ?? "Playdates"
        tags = (try? c.decodeIfPresent([String].self, forKey: .tags)) ?? []
        vaccinated = (try? c.decodeIfPresent(Bool.self, forKey: .vaccinated)) ?? false
        about = try c.decodeIfPresent(String.self, forKey: .about) ?? ""
        prompts = (try? c.decodeIfPresent([Prompt].self, forKey: .prompts)) ?? []
        photo = Validation.safePhoto(try c.decodeIfPresent(String.self, forKey: .photo))
        photos = ((try? c.decodeIfPresent([String].self, forKey: .photos)) ?? []).compactMap(Validation.safePhoto).prefix(5).map { $0 }
        city = try c.decodeIfPresent(String.self, forKey: .city) ?? ""
        createdAt = c.flexibleDouble(.createdAt) ?? 0
    }

    /// For previews and tests.
    init(id: String, ownerId: String, ownerName: String = "Mona", name: String, species: String = "Cat", breed: String = "",
         age: Int = 2, gender: String = "Female", lookingFor: String = "Playdates", about: String = "", photo: String? = nil,
         city: String = "", lat: Double? = nil, lng: Double? = nil) {
        self.id = id; self.ownerId = ownerId; self.ownerName = ownerName; self.name = name; self.species = species
        kind = nil; self.breed = breed; self.age = age; self.gender = gender; size = nil; weightKg = nil
        favActivity = nil; favFood = nil; self.lat = lat; self.lng = lng; self.lookingFor = lookingFor
        tags = []; vaccinated = true; self.about = about; prompts = []; self.photo = photo; photos = []
        self.city = city; createdAt = 0
    }
}

/// What the app sends to create a pet.
struct NewPet: Encodable {
    var ownerName: String
    var name: String
    var species: String
    var kind: String?
    var breed: String
    var age: Int
    var gender: String
    var size: String
    var weightKg: Double
    var favActivity: String
    var favFood: String
    var lookingFor: String
    var tags: [String]
    var vaccinated: Bool
    var about: String
    var prompts: [Prompt]
    var photo: String
    var city: String
    var lat: Double? = nil
    var lng: Double? = nil

    enum CodingKeys: String, CodingKey {
        case name, species, kind, breed, age, gender, size, tags, vaccinated, about, prompts, photo, city, lat, lng
        case ownerName = "owner_name", weightKg = "weight_kg", favActivity = "fav_activity", favFood = "fav_food", lookingFor = "looking_for"
    }
}

/// Lists used by the pet form (same as the other app).
enum PetOptions {
    static let species = ["Dog", "Cat", "Rabbit", "Bird", "Hamster", "Turtle", "Fish", "Horse", "Other"]
    static let tags = ["Playful", "Calm", "Energetic", "Cuddly", "Curious", "Shy", "Friendly", "Smart", "Loyal", "Good with kids", "Loves water", "Independent"]
    static let activities = ["Playing fetch", "Long walks", "Running", "Swimming", "Chasing toys", "Napping in the sun", "Climbing",
                             "Hide and seek", "Cuddles", "Car rides", "Singing", "Digging", "Exploring outside"]
    static let foods = ["Chicken", "Fish", "Beef", "Dry food", "Wet food", "Cheese", "Carrots", "Fruit", "Seeds", "Hay and greens", "Insects", "Special treats"]

    /// 1.6.3: favourites that make sense for each kind of animal (same lists as the Android app).
    static let activitiesBySpecies: [String: [String]] = [
        "Dog": ["Playing fetch", "Long walks", "Running", "Swimming", "Chasing toys", "Hide and seek", "Digging", "Car rides", "Cuddles", "Napping in the sun", "Exploring outside"],
        "Cat": ["Chasing toys", "Climbing", "Watching birds", "Hide and seek", "Scratching posts", "Napping in the sun", "Cuddles", "Exploring outside"],
        "Rabbit": ["Hopping around", "Digging", "Hide and seek", "Cuddles", "Napping in the sun", "Exploring outside"],
        "Bird": ["Singing", "Flying around", "Learning words", "Climbing", "Bathing", "Playing with toys", "Cuddles"],
        "Hamster": ["Running on the wheel", "Exploring tunnels", "Digging", "Hide and seek", "Climbing", "Napping"],
        "Turtle": ["Swimming", "Napping in the sun", "Exploring outside", "Digging"],
        "Fish": ["Swimming", "Exploring the tank", "Hiding in plants", "Chasing bubbles"],
        "Horse": ["Long walks", "Running", "Jumping", "Grooming time", "Exploring outside", "Cuddles"],
    ]
    static let foodsBySpecies: [String: [String]] = [
        "Dog": ["Chicken", "Beef", "Fish", "Dry food", "Wet food", "Carrots", "Cheese", "Special treats"],
        "Cat": ["Chicken", "Fish", "Dry food", "Wet food", "Special treats"],
        "Rabbit": ["Hay and greens", "Carrots", "Fruit", "Pellets", "Special treats"],
        "Bird": ["Seeds", "Fruit", "Hay and greens", "Insects", "Special treats"],
        "Hamster": ["Seeds", "Fruit", "Carrots", "Hay and greens", "Pellets", "Insects"],
        "Turtle": ["Hay and greens", "Fruit", "Insects", "Fish", "Pellets"],
        "Fish": ["Flakes", "Pellets", "Live food", "Hay and greens"],
        "Horse": ["Hay and greens", "Carrots", "Fruit", "Special treats"],
    ]
    static func activities(for species: String) -> [String] { activitiesBySpecies[species] ?? activities }
    static func foods(for species: String) -> [String] { foodsBySpecies[species] ?? foods }

    /// Normal weight range per species (kg), as in the other app.
    static let weightRange: [String: (Double, Double)] = [
        "Dog": (0.5, 100), "Cat": (0.5, 15), "Rabbit": (0.3, 10), "Bird": (0.01, 3), "Hamster": (0.02, 0.3),
        "Turtle": (0.01, 300), "Fish": (0.001, 30), "Horse": (50, 1200), "Other": (0.01, 1500),
    ]

    /// Same size rule as the other app: by species and weight.
    static func size(species: String, kg: Double) -> String {
        if species == "Dog" { return kg < 10 ? "Small" : kg < 25 ? "Medium" : "Large" }
        if species == "Horse" { return kg < 300 ? "Small" : kg < 550 ? "Medium" : "Large" }
        let (lo, hi) = weightRange[species] ?? (0.01, 1500)
        let third = (hi - lo) / 3
        return kg < lo + third ? "Small" : kg < lo + 2 * third ? "Medium" : "Large"
    }

    static func weightError(species: String, kg: Double?) -> String? {
        guard let kg, kg > 0 else { return "Enter the weight in kg, for example 4.5" }
        let (lo, hi) = weightRange[species] ?? (0.01, 1500)
        return kg < lo || kg > hi ? "This weight looks wrong" : nil
    }
}

extension KeyedDecodingContainer {
    /// Numbers can arrive as a number or as text (Postgres numeric); both are read.
    func flexibleDouble(_ key: Key) -> Double? {
        if let d = try? decodeIfPresent(Double.self, forKey: key) { return d }
        if let s = try? decodeIfPresent(String.self, forKey: key) { return Double(s) }
        return nil
    }
}
