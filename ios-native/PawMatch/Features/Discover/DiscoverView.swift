import SwiftUI

struct DiscoverView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = DiscoverViewModel()
    @State private var drag: CGSize = .zero
    @State private var openPet: Pet?
    @State private var openChat: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                ZStack {
                    if let pet = vm.top {
                        ScrollView {
                            PetCardContent(pet: pet, distance: vm.distance(to: pet)) { openPet = pet }
                                .padding(.bottom, 110)
                        }
                        .id(pet.id)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 26))
                        .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
                        .overlay(alignment: .topLeading) { stamp }
                        .offset(x: drag.width)
                        .rotationEffect(.degrees(Double(drag.width / 25)))
                        .gesture(DragGesture(minimumDistance: 20)
                            .onChanged { v in if abs(v.translation.width) > abs(v.translation.height) { drag = v.translation } }
                            .onEnded { v in
                                if abs(v.translation.width) > 120 { decide(v.translation.width > 0) }
                                else { withAnimation(.spring()) { drag = .zero } }
                            })
                        .padding(.horizontal, 12)
                    } else if vm.loading {
                        ProgressView()
                    } else {
                        VStack(spacing: 10) {
                            EmptyStateView(icon: "pawprint", title: t("No more pets for now"), text: vm.error)
                            Button(t("Show pets I passed again")) { Task { await vm.refresh() } }.buttonStyle(.pm(.outline)).padding(.horizontal, 40)
                        }
                    }
                }
                .frame(maxHeight: .infinity)
                .overlay(alignment: .bottom) { if vm.top != nil { actions } }
            }
            .background(Theme.bg)
            .task(id: session.activePet?.id) { await vm.start(uid: session.uid, mine: session.activePet) }
            .sheet(item: $openPet) { pet in PetDetailView(pet: pet) }
            .fullScreenCover(isPresented: Binding(get: { vm.newMatch != nil }, set: { if !$0 { vm.newMatch = nil } })) {
                if let m = vm.newMatch, let mine = session.activePet {
                    MatchView(mine: mine, other: m.pet) {
                        vm.newMatch = nil
                    } chat: {
                        openChat = m.matchId
                        vm.newMatch = nil
                    }
                }
            }
            .navigationDestination(isPresented: Binding(get: { openChat != nil }, set: { if !$0 { openChat = nil } })) {
                if let id = openChat { ChatView(matchId: id) }
            }
        }
    }

    private var header: some View {
        HStack {
            Image(systemName: "pawprint.circle.fill").font(.system(size: 26))
            Text("PawMatch").font(.system(size: 20, weight: .heavy))
            Spacer()
        }
        .padding(.horizontal, 18).padding(.vertical, 10)
    }

    @ViewBuilder private var stamp: some View {
        if abs(drag.width) > 30 {
            Text(drag.width > 0 ? "LIKE" : "PASS")
                .font(.system(size: 26, weight: .heavy))
                .foregroundStyle(drag.width > 0 ? Theme.like : Theme.muted)
                .padding(.horizontal, 12).padding(.vertical, 4)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(drag.width > 0 ? Theme.like : Theme.muted, lineWidth: 3))
                .rotationEffect(.degrees(drag.width > 0 ? -12 : 12))
                .padding(28)
                .opacity(min(1, Double(abs(drag.width) / 120)))
        }
    }

    private var actions: some View {
        HStack(spacing: 26) {
            Button { decide(false) } label: {
                Image(systemName: "xmark").font(.system(size: 26, weight: .bold)).frame(width: 64, height: 64)
                    .background(Color.white).clipShape(Circle()).shadow(color: .black.opacity(0.12), radius: 10, y: 4)
            }
            .accessibilityLabel(t("Pass")).accessibilityIdentifier("pass")
            Button { decide(true) } label: {
                Image(systemName: "checkmark").font(.system(size: 30, weight: .bold)).frame(width: 76, height: 76)
                    .background(Theme.like).clipShape(Circle()).shadow(color: .black.opacity(0.15), radius: 12, y: 5)
            }
            .accessibilityLabel(t("Like")).accessibilityIdentifier("like")
        }
        .foregroundStyle(Theme.ink)
        .padding(.bottom, 18)
    }

    private func decide(_ like: Bool) {
        withAnimation(.easeIn(duration: 0.2)) { drag = CGSize(width: like ? 600 : -600, height: 0) }
        Task {
            try? await Task.sleep(nanoseconds: 200_000_000)
            drag = .zero
            await vm.decide(like)
        }
    }
}

/// "It's a match" screen.
struct MatchView: View {
    let mine: Pet
    let other: Pet
    let close: () -> Void
    let chat: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Text(t("It's a match!")).font(.system(size: 36, weight: .heavy))
            Text(t("{a} and {b} like each other.", ["a": mine.name, "b": other.name])).foregroundStyle(Theme.ink.opacity(0.75))
            HStack(spacing: -20) {
                PetPhoto(url: mine.photo).frame(width: 130, height: 130).clipShape(Circle()).overlay(Circle().stroke(.white, lineWidth: 4))
                PetPhoto(url: other.photo).frame(width: 130, height: 130).clipShape(Circle()).overlay(Circle().stroke(.white, lineWidth: 4))
            }
            Spacer()
            Button(t("Send a message"), action: chat).buttonStyle(.pm())
            Button(t("Keep swiping"), action: close).buttonStyle(.pm(.ghost))
        }
        .padding(24)
        .background(Theme.honey.ignoresSafeArea())
    }
}
