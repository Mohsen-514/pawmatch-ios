import SwiftUI

@MainActor
final class LikedYouViewModel: ObservableObject {
    @Published private(set) var count = 0
    @Published private(set) var pets: [Pet] = []
    @Published private(set) var loading = false
    @Published var newMatch: String?

    private let repo: PetRepository
    init(repo: PetRepository = AppEnvironment.shared.pets) { self.repo = repo }

    func load(myPet: Pet?) async {
        guard let myPet else { return }
        loading = pets.isEmpty
        defer { loading = false }
        count = (try? await repo.likedYouCount(myPetId: myPet.id)) ?? 0
        // Only Gold and Premium get the list from the server; others get an empty list.
        pets = (try? await repo.likedYou(myPetId: myPet.id)) ?? []
    }

    func answer(uid: String, mine: Pet, pet: Pet, like: Bool) async {
        pets.removeAll { $0.id == pet.id }
        count = max(0, count - 1)
        newMatch = try? await repo.swipe(owner: uid, mine: mine, target: pet, liked: like)
    }
}

struct LikedYouView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = LikedYouViewModel()
    @State private var openPet: Pet?

    var body: some View {
        NavigationStack {
            Group {
                if vm.loading { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
                else if vm.pets.isEmpty {
                    EmptyStateView(icon: "heart", title: vm.count > 0 ? t("{n} pets like you", ["n": String(vm.count)]) : t("No new likes yet"),
                                   text: vm.count > 0 ? t("Gold shows who liked you") : t("Complete your profile with a photo and two prompts, then keep swiping."))
                } else {
                    List(vm.pets) { pet in
                        HStack(spacing: 12) {
                            Button { openPet = pet } label: {
                                HStack(spacing: 12) {
                                    PetPhoto(url: pet.photo).frame(width: 60, height: 60).clipShape(RoundedRectangle(cornerRadius: 14))
                                    VStack(alignment: .leading) {
                                        Text(pet.name).font(.system(size: 16, weight: .bold))
                                        Text(pet.breed.isEmpty ? pet.speciesText : pet.breed).font(.system(size: 13)).foregroundStyle(Theme.muted)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            if let mine = session.activePet {
                                Button { Task { await vm.answer(uid: session.uid, mine: mine, pet: pet, like: false) } } label: { Image(systemName: "xmark") }
                                    .buttonStyle(.bordered).accessibilityLabel(t("Pass"))
                                Button { Task { await vm.answer(uid: session.uid, mine: mine, pet: pet, like: true) } } label: { Image(systemName: "checkmark") }
                                    .buttonStyle(.borderedProminent).accessibilityLabel(t("Like"))
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(t("Liked you"))
            .task(id: session.activePet?.id) { await vm.load(myPet: session.activePet) }
            .refreshable { await vm.load(myPet: session.activePet) }
            .sheet(item: $openPet) { PetDetailView(pet: $0) }
            .alert(t("It's a match!"), isPresented: Binding(get: { vm.newMatch != nil }, set: { if !$0 { vm.newMatch = nil } })) {
                Button(t("OK")) { vm.newMatch = nil }
            } message: { Text(t("You can chat now in Chats.")) }
        }
    }
}
