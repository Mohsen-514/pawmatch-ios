import SwiftUI

struct DiscoverView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = DiscoverViewModel()
    @State private var drag: CGSize = .zero
    @State private var openPet: Pet?
    @State private var openChat: String?
    @State private var showFilters = false
    @State private var draft = DiscoverFilters.none
    @State private var plans = false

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
                            EmptyStateView(icon: "pawprint", title: t("You've seen everyone for now"),
                                           text: vm.error ?? (vm.filters.count > 0 ? t("Try removing a filter to meet more pets.")
                                                              : t("Tap Refresh to see the pets you passed on again, or invite friends with pets near you.")))
                            BusyButton(title: t("Refresh"), kind: .honey, busy: vm.refreshing) { Task { await vm.refresh() } }
                                .padding(.horizontal, 40).accessibilityIdentifier("refresh")
                            if vm.filters.count > 0 {
                                Button(t("Clear filters")) { Task { await vm.apply(.none) } }.buttonStyle(.pm(.outline)).padding(.horizontal, 40)
                            }
                            Button(t("Invite friends")) { Links.share(t("Join me on PawMatch, the app where pets find friends and playmates 🐾")) }
                                .buttonStyle(.pm(.ghost)).padding(.horizontal, 40)
                        }
                    }
                }
                .frame(maxHeight: .infinity)
                .overlay(alignment: .bottom) { if vm.top != nil { actions } }
            }
            .background(Theme.bg)
            .task(id: session.activePet?.id) { await vm.start(uid: session.uid, mine: session.activePet) }
            .sheet(item: $openPet) { pet in PetDetailView(pet: pet) }
            .sheet(isPresented: $showFilters) { filtersSheet }
            .fullScreenCover(isPresented: $plans) { PlansView() }
            .alert(vm.notice ?? "", isPresented: Binding(get: { vm.notice != nil }, set: { if !$0 { vm.notice = nil } })) { Button(t("OK")) {} }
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
            Button { draft = vm.filters; showFilters = true } label: {
                Image(systemName: "slider.horizontal.3").font(.system(size: 18, weight: .semibold)).frame(width: 42, height: 42)
                    .background(Theme.soft).clipShape(Circle())
                    .overlay(alignment: .topTrailing) { if vm.filters.count > 0 { Circle().fill(Theme.no).frame(width: 10, height: 10) } }
            }
            .buttonStyle(.plain).accessibilityLabel(t("Filters")).accessibilityIdentifier("filters")
            Spacer()
            Image(systemName: "pawprint.circle.fill").font(.system(size: 26))
            Text("PawMatch").font(.system(size: 20, weight: .heavy))
            Spacer()
            NavigationLink { NotificationsView() } label: {
                Image(systemName: "bell").font(.system(size: 18, weight: .semibold)).frame(width: 42, height: 42).background(Theme.soft).clipShape(Circle())
            }
            .buttonStyle(.plain).accessibilityLabel(t("Notifications"))
        }
        .padding(.horizontal, 18).padding(.vertical, 10)
    }

    private var filtersSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(t("Pets of the same kind as {name} and pets near you come first.", ["name": session.activePet?.name ?? ""]))
                        .foregroundStyle(Theme.muted)
                    SectionTitle(text: t("Species"))
                    FlowLayout { ForEach([""] + PetOptions.species, id: \.self) { v in Chip(title: v.isEmpty ? t("Any") : t(v), on: draft.species == v) { draft.species = v } } }
                    SectionTitle(text: t("Gender"))
                    FlowLayout { ForEach(["", "Female", "Male"], id: \.self) { v in Chip(title: v.isEmpty ? t("Any") : t(v), on: draft.gender == v) { draft.gender = v } } }
                    SectionTitle(text: t("Distance"))
                    if session.activePet?.lat == nil {
                        Text(t("Add your location in your pet profile to filter by distance.")).foregroundStyle(Theme.muted)
                    } else {
                        FlowLayout {
                            ForEach([0, 5, 10, 25, 50], id: \.self) { v in
                                Chip(title: v == 0 ? t("Any distance") : t("Within {n} km", ["n": String(v)]), on: draft.km == v) { draft.km = v }
                            }
                        }
                    }
                    SectionTitle(text: t("Looking for"))
                    FlowLayout { ForEach(["", "Playdates", "Friends"], id: \.self) { v in Chip(title: v.isEmpty ? t("Any") : t(v), on: draft.look == v) { draft.look = v } } }
                    Button(t("Apply")) { showFilters = false; Task { await vm.apply(draft) } }.buttonStyle(.pm(.ink)).padding(.top, 18)
                        .accessibilityIdentifier("apply-filters")
                    Button(t("Clear filters")) { showFilters = false; Task { await vm.apply(.none) } }.buttonStyle(.pm(.ghost))
                }
                .padding(20)
            }
            .navigationTitle(t("Filters"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(t("Close")) { showFilters = false } } }
        }
        .presentationDetents([.large])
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
