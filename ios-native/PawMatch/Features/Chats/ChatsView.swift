import SwiftUI

struct ChatsView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = ChatsViewModel()

    private var myPetIds: Set<String> { Set(session.pets.map(\.id)) }

    var body: some View {
        NavigationStack {
            Group {
                if vm.loading { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
                else if vm.rows.isEmpty {
                    EmptyStateView(icon: "bubble.left.and.bubble.right", title: t("No matches yet"), text: t("Pets who already like you are waiting in Liked you."))
                } else {
                    List(vm.rows) { row in
                        NavigationLink { ChatView(matchId: row.id) } label: { ChatRowView(row: row, uid: session.uid) }
                    }
                    .listStyle(.plain)
                    .refreshable { await vm.load(myPetIds: myPetIds) }
                }
            }
            .navigationTitle(t("Chats"))
            .task { await vm.keepFresh(myPetIds: myPetIds) }
        }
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
                Text(row.match.lastText ?? t("Say hi!")).font(.system(size: 14)).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                if row.match.lastAt > 0 { Text(Format.time(row.match.lastAt)).font(.system(size: 12)).foregroundStyle(Theme.muted) }
                if row.match.isUnread(for: uid) { Circle().fill(Theme.honey).frame(width: 10, height: 10) }
            }
        }
        .padding(.vertical, 6)
    }
}

struct ChatView: View {
    let matchId: String
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm: ChatViewModel
    @State private var openPet: Pet?

    init(matchId: String) {
        self.matchId = matchId
        _vm = StateObject(wrappedValue: ChatViewModel(matchId: matchId))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(vm.messages) { m in bubble(m).id(m.id) }
                    }
                    .padding(14)
                }
                .onChange(of: vm.messages.count) { _ in
                    if let last = vm.messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                }
            }
            if let e = vm.error { Text(e).font(.system(size: 13)).foregroundStyle(Theme.no).padding(.horizontal) }
            HStack(spacing: 10) {
                TextField(t("Write a message…"), text: $vm.draft, axis: .vertical)
                    .lineLimit(1...4).padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 22))
                    .accessibilityIdentifier("chat-input")
                Button { Task { await vm.send(uid: session.uid) } } label: {
                    Image(systemName: "arrow.up").font(.system(size: 18, weight: .bold)).frame(width: 44, height: 44)
                        .background(vm.canSend ? Theme.honey : Theme.line).clipShape(Circle())
                }
                .disabled(!vm.canSend).accessibilityLabel(t("Send")).accessibilityIdentifier("chat-send")
            }
            .padding(10)
        }
        .navigationTitle(vm.other?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let p = vm.other {
                ToolbarItem(placement: .primaryAction) {
                    Button { openPet = p } label: { PetPhoto(url: p.photo).frame(width: 32, height: 32).clipShape(Circle()) }
                        .accessibilityLabel(t("View {name}", ["name": p.name]))
                }
            }
        }
        .sheet(item: $openPet) { PetDetailView(pet: $0) }
        .task { await vm.loadOther(myPetIds: Set(session.pets.map(\.id))) }
        .task { await vm.keepFresh() }
    }

    private func bubble(_ m: Message) -> some View {
        let mine = m.senderId == session.uid
        return HStack {
            if mine { Spacer(minLength: 50) }
            VStack(alignment: .leading, spacing: 6) {
                if let img = m.image { PetPhoto(url: img).frame(width: 200, height: 200).clipShape(RoundedRectangle(cornerRadius: 14)) }
                if let text = m.text { Text(text).font(.system(size: 16)) }
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(mine ? Theme.honey : Theme.soft)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            if !mine { Spacer(minLength: 50) }
        }
    }
}
