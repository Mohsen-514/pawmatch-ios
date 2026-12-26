import SwiftUI

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var askSignOut = false
    @Published var askDelete = false
    @Published private(set) var error: String?

    func delete(session: SessionStore) async {
        do { try await session.deleteAccount() }
        catch { self.error = t("Something went wrong. Please try again.") }
    }
}

struct ProfileView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = ProfileViewModel()
    @State private var addPet = false

    var body: some View {
        NavigationStack {
            List {
                if let pet = session.activePet {
                    Section {
                        HStack(spacing: 14) {
                            PetPhoto(url: pet.photo).frame(width: 74, height: 74).clipShape(Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(pet.name), \(pet.age)").font(.system(size: 22, weight: .heavy))
                                Text([pet.breed, t("with {name}", ["name": session.profile?.name ?? ""])].filter { !$0.isEmpty }.joined(separator: " · "))
                                    .font(.system(size: 14)).foregroundStyle(Theme.muted)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }

                Section(t("My pets")) {
                    ForEach(session.pets) { p in
                        Button { session.activePetId = p.id } label: {
                            HStack {
                                PetPhoto(url: p.photo).frame(width: 40, height: 40).clipShape(Circle())
                                Text(p.name).foregroundStyle(Theme.ink)
                                Spacer()
                                if p.id == session.activePet?.id { Text(t("Swiping as")).font(.system(size: 12)).foregroundStyle(Theme.muted) }
                            }
                        }
                    }
                    Button { addPet = true } label: { Label(t("Add pet"), systemImage: "plus") }
                }

                Section(t("Settings")) {
                    NavigationLink { OwnerEditView(profile: session.profile) } label: {
                        Label(session.profile?.ownerOn == true ? t("My owner profile") : t("Make my owner profile (optional)"), systemImage: "person.text.rectangle")
                    }
                    .accessibilityIdentifier("my-owner-profile")
                    HStack {
                        Label(t("Language"), systemImage: "globe")
                        Spacer()
                        LanguagePicker()
                    }
                    Button { vm.askSignOut = true } label: { Label(t("Sign out"), systemImage: "rectangle.portrait.and.arrow.right") }
                    Button(role: .destructive) { vm.askDelete = true } label: { Label(t("Delete my account"), systemImage: "trash") }
                }
                if let e = vm.error { Text(e).foregroundStyle(Theme.no) }
                Section {
                    Text("PawMatch \(Config.appVersion) · Swift").font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
            }
            .navigationTitle(t("Profile"))
            .refreshable { await session.reload() }
            .sheet(isPresented: $addPet) { AddPetView(closable: true) }
            .confirmationDialog(t("Sign out?"), isPresented: $vm.askSignOut, titleVisibility: .visible) {
                Button(t("Sign out"), role: .destructive) { Task { await session.signOut() } }
            }
            .confirmationDialog(t("Delete your account?"), isPresented: $vm.askDelete, titleVisibility: .visible) {
                Button(t("Delete"), role: .destructive) { Task { await vm.delete(session: session) } }
            } message: {
                Text(t("This deletes your profile, your pets, your likes, posts and bookings, and closes your chats. It cannot be undone."))
            }
        }
    }
}
