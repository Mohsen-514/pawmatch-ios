import XCTest
@testable import PawMatch

@MainActor
final class ViewModelTests: XCTestCase {
    private let me = Pet(id: "p-me", ownerId: "u-me", name: "Luna")
    private func pet(_ id: String) -> Pet { Pet(id: id, ownerId: "u-\(id)", name: "Pet \(id)") }

    // MARK: Auth

    func testAuthRejectsBadEmailAndShortPassword() async {
        let auth = FakeAuth()
        let vm = AuthViewModel(auth: auth)
        vm.open(.signUp)
        vm.email = "not-an-email"
        vm.password = "123"
        await vm.submit()
        XCTAssertNotNil(vm.emailError)
        XCTAssertNotNil(vm.passwordError)
        XCTAssertTrue(auth.signedUp.isEmpty)
    }

    func testAuthSignsUpWithGoodInput() async {
        let auth = FakeAuth()
        let vm = AuthViewModel(auth: auth)
        vm.open(.signUp)
        vm.email = "mona@example.com"
        vm.password = "a-good-password"
        await vm.submit()
        XCTAssertEqual(auth.signedUp, ["mona@example.com"])
        XCTAssertNil(vm.error)
    }

    func testWrongPasswordShowsFriendlyMessage() async {
        let auth = FakeAuth()
        auth.fail = true
        let vm = AuthViewModel(auth: auth)
        vm.open(.signIn)
        vm.email = "mona@example.com"
        vm.password = "wrong-pass"
        await vm.submit()
        XCTAssertNotNil(vm.error)
    }

    // MARK: Discover

    func testDiscoverLoadsSkipsMyOwnPetsAndMakesMatch() async {
        let pets = FakePets()
        pets.feed = [pet("a"), pet("b"), Pet(id: "mine2", ownerId: "u-me", name: "Mine")]
        pets.likesMe = ["a"]
        let vm = DiscoverViewModel(pets: pets)
        await vm.start(uid: "u-me", mine: me)
        XCTAssertEqual(vm.deck.map(\.id), ["a", "b"])
        await vm.decide(true)
        XCTAssertEqual(vm.newMatch?.matchId, "p-me_a")
        XCTAssertEqual(vm.top?.id, "b")
        await vm.decide(false)
        XCTAssertEqual(pets.swipes.map(\.1), [true, false])
    }

    func testFailedSwipePutsTheCardBack() async {
        let pets = FakePets()
        pets.feed = [pet("a")]
        let vm = DiscoverViewModel(pets: pets)
        await vm.start(uid: "u-me", mine: me)
        pets.failSwipe = true
        await vm.decide(true)
        XCTAssertEqual(vm.top?.id, "a")
        XCTAssertNotNil(vm.error)
    }

    // MARK: Owner profile

    func testOwnerProfileRejectsPhoneNumbersInBio() async {
        let owners = FakeOwners()
        let vm = OwnerEditViewModel(profile: UserProfile(id: "u-me", name: "Mona"), env: fakeEnv(owners: owners))
        vm.bio = "Call me on 0101 234 5678"
        let ok = await vm.save()
        XCTAssertFalse(ok)
        XCTAssertNotNil(vm.err("bio"))
        XCTAssertTrue(owners.saved.isEmpty)
    }

    func testOwnerProfileDefaultsToMatchOnlyAndSaves() async {
        let owners = FakeOwners()
        let vm = OwnerEditViewModel(profile: UserProfile(id: "u-me", name: "Mona", city: "Maadi"), env: fakeEnv(owners: owners))
        XCTAssertEqual(vm.visibility, .match)
        vm.bio = "I love cats very much."
        let ok = await vm.save()
        XCTAssertTrue(ok)
        XCTAssertEqual(owners.saved.first?.visibility, .match)
        XCTAssertEqual(owners.saved.first?.city, "Maadi")
    }

    func testBlockCallsTheServer() async {
        let owners = FakeOwners()
        let vm = OwnerProfileViewModel(owners: owners)
        await vm.block(id: "u-x")
        XCTAssertEqual(owners.blocked, ["u-x"])
        XCTAssertTrue(vm.blocked)
    }

    // MARK: Pet form

    func testAddPetNeedsPhotoAndRequiredFields() async {
        let pets = FakePets()
        let vm = AddPetViewModel(uid: "u-me", profile: UserProfile(id: "u-me", name: "Mona", city: "Maadi"), env: fakeEnv(pets: pets))
        let ok = await vm.save()
        XCTAssertFalse(ok)
        XCTAssertNotNil(vm.err("photo"))
        XCTAssertNotNil(vm.err("name"))
        XCTAssertTrue(pets.created.isEmpty)
    }

    // MARK: Chat

    func testChatSendsTrimmedText() async {
        let chats = FakeChats()
        let vm = ChatViewModel(matchId: "a_b", env: fakeEnv(chats: chats))
        vm.draft = "  hello  "
        await vm.send(uid: "u-me")
        XCTAssertEqual(chats.sent, ["hello"])
        XCTAssertEqual(vm.draft, "")
        XCTAssertEqual(vm.messages.count, 1)
    }

    // MARK: Helpers

    func testSizeAndWeightRules() {
        XCTAssertEqual(PetOptions.size(species: "Dog", kg: 30), "Large")
        XCTAssertEqual(PetOptions.size(species: "Dog", kg: 5), "Small")
        XCTAssertNotNil(PetOptions.weightError(species: "Cat", kg: 40))
        XCTAssertNil(PetOptions.weightError(species: "Cat", kg: 4.5))
    }

    func testOnlyOurPhotosAreShown() {
        XCTAssertNil(Validation.safePhoto("https://tracker.example/x.jpg"))
        XCTAssertNotNil(Validation.safePhoto("https://res.cloudinary.com/xdzhbz0f/image/upload/x.jpg"))
    }

    func testArabicTexts() {
        let l = L10n()
        l.language = .arabic
        XCTAssertEqual(l.t("Save"), "حفظ")
        XCTAssertEqual(l.t("Not in the list"), "Not in the list")
        l.language = .english
    }
}
