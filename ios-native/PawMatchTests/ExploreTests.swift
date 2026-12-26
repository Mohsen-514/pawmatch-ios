import XCTest
@testable import PawMatch

final class FakeCommunity: CommunityRepository {
    var list: [Post] = []
    var created: [NewPost] = []
    var liked: [(String, Bool)] = []
    func posts(limit: Int) async throws -> [Post] { list }
    func post(id: String) async throws -> Post? { list.first { $0.id == id } }
    func create(_ p: NewPost) async throws { created.append(p) }
    func edit(id: String, text: String, details: String?) async throws {}
    func setResolved(id: String, resolved: Bool) async throws {}
    func delete(id: String) async throws { list.removeAll { $0.id == id } }
    func toggleLike(id: String, liked: Bool) async throws { self.liked.append((id, liked)) }
    func likers(id: String) async throws -> [String] { [] }
    func comments(postId: String) async throws -> [Comment] { [] }
    func addComment(postId: String, text: String, parentId: String?) async throws {}
    func editComment(id: String, text: String) async throws {}
    func deleteComment(id: String) async throws {}
    func toggleCommentLike(id: String, liked: Bool) async throws {}
}

final class FakePlaces: PlacesRepository {
    func going(placeId: String) async throws -> [GoingCount] { [] }
    func myCheckIn(placeId: String) async throws -> (id: String, slot: String)? { nil }
    func checkIn(placeId: String, slot: String, species: String) async throws {}
    func cancelCheckIn(id: String) async throws {}
    func reviews(targetId: String) async throws -> [Review] { [] }
    func addReview(targetId: String, rating: Int, text: String, photo: String?) async throws {}
    func deleteReview(id: String) async throws {}
    func reviewSummary(ids: [String]) async throws -> [String: (Double, Int)] { [:] }
}

final class FakeBookings: BookingRepository {
    func create(_ b: NewBooking) async throws -> String { "b1" }
    func mine(uid: String) async throws -> [Booking] { [] }
    func cancel(id: String) async throws {}
}

final class FakeBusinesses: BusinessRepository {
    func list() async throws -> [Business] { [] }
    func get(id: String) async throws -> Business? { nil }
    func mine(uid: String) async throws -> Business? { nil }
    func save(uid: String, _ b: BusinessInput, id: String?) async throws {}
    func delete(id: String) async throws {}
    func demoPurchase(plan: String, method: String) async throws -> Payment { throw AppError.message("demo") }
}

final class FakePlans: PlansRepository {
    func demoPurchase(planId: String, method: String) async throws -> Payment { throw AppError.message("demo") }
    func payments() async throws -> [Payment] { [] }
}

func fakeExplore(community: FakeCommunity = FakeCommunity()) -> ExploreEnvironment {
    ExploreEnvironment(community: community, places: FakePlaces(), bookings: FakeBookings(), businesses: FakeBusinesses(), plans: FakePlans())
}

@MainActor
final class ExploreTests: XCTestCase {
    func testContentLoadsFromTheApp() {
        let c = ExploreContent.shared
        XCTAssertEqual(c.clinics.count, 18)
        XCTAssertEqual(c.places.count, 18)
        XCTAssertEqual(c.guides.count, 7)
        XCTAssertFalse(c.providers.isEmpty)
    }

    func testLostNearShowsOnlyCloseRecentOthers() async {
        let community = FakeCommunity()
        let now = Format.nowMs()
        community.list = [
            Post(id: "near", ownerId: "other", petId: "p2", text: "Lost", kind: .lost, at: now, lat: 30.03, lng: 31.47),
            Post(id: "far", ownerId: "other", petId: "p3", text: "Lost", kind: .lost, at: now, lat: 31.2, lng: 29.9),
            Post(id: "mine", ownerId: "me", petId: "p1", text: "Lost", kind: .lost, at: now, lat: 30.03, lng: 31.47),
            Post(id: "old", ownerId: "other", petId: "p4", text: "Lost", kind: .lost, at: now - 8 * 86_400_000, lat: 30.03, lng: 31.47),
        ]
        let vm = CommunityViewModel(env: fakeExplore(community: community), app: fakeEnv())
        await vm.load()
        let myPet = Pet(id: "p1", ownerId: "me", name: "Luna", lat: 30.031, lng: 31.471)
        XCTAssertEqual(vm.lostNear(uid: "me", pet: myPet).map(\.0.id), ["near"])
    }

    func testFiltersBySpecies() async {
        let community = FakeCommunity()
        community.list = [
            Post(id: "d", ownerId: "a", petId: "p1", text: "Dog", petSpecies: "Dog"),
            Post(id: "c", ownerId: "a", petId: "p2", text: "Cat", petSpecies: "Cat"),
        ]
        let vm = CommunityViewModel(env: fakeExplore(community: community), app: fakeEnv())
        await vm.load()
        vm.filter = "Cats"
        XCTAssertEqual(vm.shown.map(\.id), ["c"])
    }

    func testContestPostNeedsAPhoto() async {
        let community = FakeCommunity()
        let vm = CommunityViewModel(env: fakeExplore(community: community), app: fakeEnv())
        vm.kind = .contest
        vm.text = "My cat"
        await vm.post(uid: "me", ownerName: "Mona", pet: Pet(id: "p1", ownerId: "me", name: "Luna"))
        XCTAssertNotNil(vm.alert)
        XCTAssertTrue(community.created.isEmpty)
    }

    func testMomentIsPosted() async {
        let community = FakeCommunity()
        let vm = CommunityViewModel(env: fakeExplore(community: community), app: fakeEnv())
        vm.text = "Hello"
        await vm.post(uid: "me", ownerName: "Mona", pet: Pet(id: "p1", ownerId: "me", name: "Luna"))
        XCTAssertEqual(community.created.first?.text, "Hello")
        XCTAssertEqual(vm.text, "")
    }

    func testEmergencyShowsOnly24hClinics() {
        let vm = ServicesViewModel(env: fakeExplore())
        vm.category = "Emergency"
        XCTAssertTrue(vm.clinics(origin: nil).allSatisfy { $0.0.is24 })
        XCTAssertTrue(vm.samples.isEmpty)
    }

    func testBusinessFormRules() {
        var f = BusinessInput(type: "")
        var e = MyBusinessViewModel.check(f, price: "abc", link: "facebook.com")
        XCTAssertNotNil(e["name"]); XCTAssertNotNil(e["type"]); XCTAssertNotNil(e["phone"]); XCTAssertNotNil(e["price"]); XCTAssertNotNil(e["link"])
        f = BusinessInput(name: "Happy Paws", type: "Grooming", area: "New Cairo", address: "Street 90, building 5", phone: "+20 101 234 5678")
        e = MyBusinessViewModel.check(f, price: "250", link: "https://facebook.com/x")
        XCTAssertTrue(e.isEmpty)
        XCTAssertEqual(MyBusinessViewModel.normPhone("+20 101 234 5678"), "01012345678")
    }

    func testPlansPickTier() {
        let vm = PlansViewModel(tier: "gold", repo: FakePlans())
        XCTAssertEqual(vm.plan.price, 129)
        vm.pick("premium")
        XCTAssertEqual(vm.plan.id, "p1")
        XCTAssertEqual(vm.plans.map(\.id), ["p1", "p3"])
    }

    func testProfileCompletion() {
        let pet = Pet(id: "p1", ownerId: "me", name: "Luna", photo: "https://res.cloudinary.com/x.jpg")
        XCTAssertTrue(ProfileViewModel.incomplete(pet))
        XCTAssertGreaterThan(ProfileViewModel.completion(pet, city: "Cairo"), 0)
    }

    func testProviderSignupNeedsName() async {
        let vm = AuthViewModel(auth: FakeAuth())
        vm.open(.signUpProvider)
        vm.email = "biz@example.com"; vm.password = "a-good-password-1"
        await vm.submit()
        XCTAssertNotNil(vm.nameError)
        PendingSignup.clear()
    }

    func testProviderProfileDecodes() throws {
        let json = #"{"id":"u1","name":"Biz","account_type":"provider"}"#.data(using: .utf8)!
        let p = try JSONDecoder().decode(UserProfile.self, from: json)
        XCTAssertTrue(p.isProvider)
        let o = try JSONDecoder().decode(UserProfile.self, from: #"{"id":"u2","name":"Mona"}"#.data(using: .utf8)!)
        XCTAssertFalse(o.isProvider)
    }
}
