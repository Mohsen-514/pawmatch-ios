import SwiftUI

@MainActor
final class PetDetailViewModel: ObservableObject {
    @Published private(set) var owner: OwnerProfile?
    @Published var reported = false
    private let owners: OwnerRepository
    private let pets: PetRepository

    init(env: AppEnvironment = .shared) { owners = env.owners; pets = env.pets }

    /// The owner card shows only when the owner made a profile and lets me see it.
    func load(pet: Pet, myUid: String) async {
        guard pet.ownerId != myUid else { return }
        do {
            let o = try await owners.ownerProfile(id: pet.ownerId)
            owner = (o?.on ?? false) ? o : nil
        } catch {
            owner = nil
        }
    }

    func report(pet: Pet, reporter: String, reason: String) async {
        try? await pets.report(reporter: reporter, petId: pet.id, reason: reason)
        reported = true
    }
}

/// Full profile of another pet, with the owner card and report.
struct PetDetailView: View {
    let pet: Pet
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm = PetDetailViewModel()
    @State private var askReport = false

    var body: some View {
        NavigationStack {
            ScrollView {
                PetCardContent(pet: pet)
                if let o = vm.owner {
                    NavigationLink { OwnerProfileView(ownerId: o.id) } label: { OwnerCardView(owner: o, petName: pet.name) }
                        .buttonStyle(.plain).padding(.horizontal, 16)
                        .accessibilityIdentifier("owner-card")
                }
                if pet.ownerId != session.uid {
                    Button(t("Block or report {name}", ["name": pet.name])) { askReport = true }
                        .font(.system(size: 13)).foregroundStyle(Theme.muted).padding(.vertical, 18)
                }
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button { dismiss() } label: { Image(systemName: "xmark") } } }
            .task { await vm.load(pet: pet, myUid: session.uid) }
            .confirmationDialog(t("Report {name}", ["name": pet.name]), isPresented: $askReport, titleVisibility: .visible) {
                ForEach(["Fake profile", "Rude or harassing", "Asked for money or to sell an animal", "Something else"], id: \.self) { r in
                    Button(t(r), role: .destructive) { Task { await vm.report(pet: pet, reporter: session.uid, reason: r); dismiss() } }
                }
                Button(t("Cancel"), role: .cancel) {}
            }
        }
    }
}

/// Small "Luna's human" card.
struct OwnerCardView: View {
    let owner: OwnerProfile
    let petName: String
    var body: some View {
        HStack(spacing: 12) {
            InitialAvatar(name: owner.name, photo: owner.photo, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(t("{name}'s human", ["name": petName])).font(.system(size: 12)).foregroundStyle(Theme.muted)
                HStack(spacing: 6) {
                    Text(owner.name).font(.system(size: 16, weight: .bold))
                    if owner.verified { VerifiedBadge() }
                }
                let line = [owner.city, owner.experience].filter { !$0.isEmpty }.joined(separator: " · ")
                if !line.isEmpty { Text(line).font(.system(size: 13)).foregroundStyle(Theme.muted).lineLimit(1) }
            }
            Spacer()
            Text(t("See profile")).font(.system(size: 13, weight: .bold))
        }
        .padding(14)
        .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.line))
    }
}

struct VerifiedBadge: View {
    var body: some View {
        Label(t("Verified"), systemImage: "checkmark.seal.fill")
            .font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.ok)
            .padding(.horizontal, 8).padding(.vertical, 3).background(Theme.ok.opacity(0.12)).clipShape(Capsule())
    }
}
