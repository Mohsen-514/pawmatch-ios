import PhotosUI
import SwiftUI

struct ChatsView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = ChatsViewModel()
    @State private var plans = false

    private var myPetIds: Set<String> { Set(session.pets.map(\.id)) }

    var body: some View {
        NavigationStack {
            Group {
                if vm.loading { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
                else if vm.rows.isEmpty {
                    EmptyStateView(icon: "bubble.left.and.bubble.right", title: t("No matches yet"), text: t("Pets who already like you are waiting in Liked you."))
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            if !vm.queue.isEmpty {
                                Text(t("Match queue") + " · \(vm.queue.count)").font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.muted).padding(.top, 4)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 12) { ForEach(vm.queue) { row in queueItem(row) } }.padding(.horizontal, 18).padding(.vertical, 8)
                                }
                                .padding(.horizontal, -18)
                            }
                            Text(t("Conversations")).font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.muted).padding(.top, 14).padding(.bottom, 4)
                            if vm.conversations.isEmpty { Text(t("Start a chat from your match queue.")).foregroundStyle(Theme.muted) }
                            ForEach(vm.conversations) { row in
                                NavigationLink { ChatView(matchId: row.id) } label: { ChatRowView(row: row, uid: session.uid) }.buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 18).padding(.bottom, 30)
                    }
                    .refreshable { await vm.load(myPetIds: myPetIds) }
                }
            }
            .navigationTitle(t("Chats"))
            .task { await vm.keepFresh(myPetIds: myPetIds) }
            .fullScreenCover(isPresented: $plans) { PlansView(why: "Give your matches 24 more hours") }
            .alert(vm.alert ?? "", isPresented: Binding(get: { vm.alert != nil }, set: { if !$0 { vm.alert = nil } })) { Button(t("OK")) {} }
        }
    }

    private func queueItem(_ row: ChatRow) -> some View {
        let m = row.match
        let hours = max(1, Int((m.msLeft / 3_600_000).rounded(.up)))
        let soon = hours <= 6 && !m.extended
        return VStack(spacing: 2) {
            NavigationLink { ChatView(matchId: row.id) } label: {
                VStack(spacing: 2) {
                    ZStack {
                        PetPhoto(url: row.other?.photo).frame(width: 66, height: 66).clipShape(Circle())
                        Circle().stroke(Theme.line, lineWidth: 4).frame(width: 76, height: 76)
                        Circle().trim(from: 0, to: CGFloat(min(1, m.msLeft / 86_400_000))).stroke(Theme.honey, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90)).frame(width: 76, height: 76)
                    }
                    .frame(width: 80, height: 80)
                    Text(row.other?.name ?? " ").font(.system(size: 13, weight: .bold)).lineLimit(1)
                    Text(hours < 24 ? t("{n}h left", ["n": String(hours)]) : t("Say hi")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
            }
            .buttonStyle(.plain)
            if soon {
                Button {
                    if session.profile?.isGold == true { Task { await vm.extend(m.id, myPetIds: myPetIds) } } else { plans = true }
                } label: {
                    Text(vm.extending == m.id ? "…" : "+24h").font(.system(size: 11, weight: .heavy)).padding(.horizontal, 8).padding(.vertical, 2)
                        .background(Theme.honey).clipShape(Capsule())
                }
                .buttonStyle(.plain).disabled(vm.extending == m.id)
            }
        }
        .frame(width: 84)
    }
}

private struct ChatRowView: View {
    let row: ChatRow
    let uid: String
    var body: some View {
        HStack(spacing: 12) {
            PetPhoto(url: row.other?.photo).frame(width: 56, height: 56).clipShape(Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(row.other?.name ?? "…").font(.system(size: 16, weight: .bold))
                Text(row.match.lastText ?? t("Say hi!")).font(.system(size: 15, weight: row.match.isUnread(for: uid) ? .bold : .regular))
                    .foregroundStyle(row.match.isUnread(for: uid) ? Theme.ink : Theme.muted).lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                if row.match.lastAt > 0 { Text(Format.short(row.match.lastAt)).font(.system(size: 13)).foregroundStyle(Theme.muted) }
                if row.match.lastSender != uid {
                    Text(t("Your move")).font(.system(size: 12, weight: .heavy)).padding(.horizontal, 9).padding(.vertical, 2).background(Theme.honey).clipShape(Capsule())
                }
            }
        }
        .padding(.vertical, 6)
    }
}

struct ChatView: View {
    let matchId: String
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm: ChatViewModel
    @State private var openPet: Pet?
    @State private var plans = false
    @State private var menu = false
    @State private var askUnmatch = false
    @State private var askReport = false
    @State private var pick: PhotosPickerItem?

    init(matchId: String) {
        self.matchId = matchId
        _vm = StateObject(wrappedValue: ChatViewModel(matchId: matchId))
    }

    var body: some View {
        VStack(spacing: 0) {
            if vm.loaded && vm.messages.isEmpty {
                VStack(spacing: 10) {
                    Spacer()
                    PetPhoto(url: vm.other?.photo).frame(width: 110, height: 110).clipShape(Circle())
                    Text(t("Make the first move")).font(.system(size: 22, weight: .heavy))
                    Text(t("Pick an opener or write your own.")).foregroundStyle(Theme.muted)
                    if session.profile?.isGold == true {
                        FlowLayout {
                            ForEach(ExploreContent.shared.openers, id: \.self) { q in
                                Chip(title: t(q)) { Task { await vm.sendOpener(t(q), uid: session.uid) } }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 6) {
                            ForEach(vm.messages) { m in bubble(m).id(m.id) }
                        }
                        .padding(14)
                    }
                    .onChange(of: vm.messages.count) { _ in
                        if let last = vm.messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                    }
                }
            }
            if let e = vm.error { Text(e).font(.system(size: 13)).foregroundStyle(Theme.no).padding(.horizontal) }
            if vm.loaded && vm.messages.isEmpty && session.profile?.isGold != true {
                // Bumble-style: the first message needs Gold. The other owner can still write first.
                VStack(alignment: .leading, spacing: 6) {
                    Text(t("Only Gold members can start the chat")).font(.system(size: 16, weight: .bold))
                    Text(t("{owner} can write first, or get Gold to say hi now.", ["owner": vm.other?.ownerName ?? t("The owner")])).foregroundStyle(Theme.muted)
                    Button { plans = true } label: { Label(t("Get Gold"), systemImage: "star.fill") }.buttonStyle(.pm(.honey)).padding(.top, 6)
                }
                .padding(16).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 18)).padding(12)
                .accessibilityIdentifier("gold-to-start")
            } else {
                HStack(spacing: 10) {
                    PhotosPicker(selection: $pick, matching: .images) {
                        Image(systemName: "photo").font(.system(size: 18)).frame(width: 44, height: 44).background(Theme.soft).clipShape(Circle())
                    }
                    .accessibilityLabel(t("Photo"))
                    TextField(t("Send a message"), text: $vm.draft, axis: .vertical)
                        .lineLimit(1...4).padding(.horizontal, 14).padding(.vertical, 10)
                        .background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 22))
                        .accessibilityIdentifier("chat-input")
                    Button { Task { await vm.send(uid: session.uid) } } label: {
                        Group { if vm.sending { ProgressView().tint(.white) } else { Text(t("Send")).font(.system(size: 15, weight: .heavy)) } }
                            .foregroundStyle(.white).padding(.horizontal, 16).frame(height: 44).background(Theme.ink).clipShape(Capsule())
                            .opacity(vm.canSend ? 1 : 0.35)
                    }
                    .disabled(!vm.canSend).accessibilityIdentifier("chat-send")
                }
                .padding(10)
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Button { openPet = vm.other } label: {
                    HStack(spacing: 8) {
                        PetPhoto(url: vm.other?.photo).frame(width: 34, height: 34).clipShape(Circle())
                        VStack(alignment: .leading, spacing: 0) {
                            Text(vm.other?.name ?? "").font(.system(size: 15, weight: .bold))
                            Text([vm.other?.ownerName ?? "", vm.other?.city ?? ""].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.system(size: 12)).foregroundStyle(Theme.muted)
                        }
                    }
                    .foregroundStyle(Theme.ink)
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { menu = true } label: { Image(systemName: "ellipsis") }.accessibilityIdentifier("chat-menu")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $openPet) { PetDetailView(pet: $0) }
        .fullScreenCover(isPresented: $plans) { PlansView(why: "Start the chat and plan a playdate") }
        .confirmationDialog("", isPresented: $menu) {
            if let p = vm.other { Button(t("View {name}", ["name": p.name])) { openPet = p } }
            Button(t("Unmatch"), role: .destructive) { askUnmatch = true }
            Button(t("Report")) { askReport = true }
            Button(t("Cancel"), role: .cancel) {}
        }
        .confirmationDialog(t("Unmatch?"), isPresented: $askUnmatch, titleVisibility: .visible) {
            Button(t("Unmatch"), role: .destructive) { Task { await vm.unmatch() } }
        } message: { Text(t("This chat will disappear for both of you.")) }
        .confirmationDialog(t("Report {name}", ["name": vm.other?.name ?? ""]), isPresented: $askReport, titleVisibility: .visible) {
            ForEach(["Fake profile", "Rude or harassing", "Asked for money or to sell an animal", "Something else"], id: \.self) { r in
                Button(t(r), role: .destructive) { Task { await vm.report(reason: r, uid: session.uid) } }
            }
            Button(t("Cancel"), role: .cancel) {}
        }
        .onChange(of: vm.closed) { c in if c { dismiss() } }
        .onChange(of: pick) { item in
            guard let item else { return }
            Task { if let d = try? await item.loadTransferable(type: Data.self) { await vm.sendPhoto(d, uid: session.uid) }; pick = nil }
        }
        .task { await vm.loadOther(myPetIds: Set(session.pets.map(\.id))) }
        .task { await vm.keepFresh() }
    }

    private func bubble(_ m: Message) -> some View {
        let mine = m.senderId == session.uid
        let seen = mine && m.id == vm.lastMine(uid: session.uid)?.id && vm.seenAt(uid: session.uid) >= m.at
        return VStack(alignment: mine ? .trailing : .leading, spacing: 2) {
            HStack {
                if mine { Spacer(minLength: 50) }
                VStack(alignment: .leading, spacing: 6) {
                    if let img = m.image { PetPhoto(url: img).frame(width: 200, height: 200).clipShape(RoundedRectangle(cornerRadius: 14)) }
                    if let text = m.text, !text.isEmpty { Text(text).font(.system(size: 16)) }
                }
                .padding(.horizontal, m.image != nil ? 4 : 14).padding(.vertical, m.image != nil ? 4 : 10)
                .background(mine ? Theme.honey : Theme.soft)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                if !mine { Spacer(minLength: 50) }
            }
            Text(Format.time(m.at) + (seen ? " · " + t("Seen") : "")).font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.horizontal, 6)
        }
    }
}
