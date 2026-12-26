import PhotosUI
import SwiftUI

struct CommunityView: View {
    @EnvironmentObject private var session: SessionStore
    @EnvironmentObject private var lang: L10n
    @StateObject private var vm = CommunityViewModel()
    @State private var pick: PhotosPickerItem?
    @State private var editText = ""
    @State private var editDetails = ""

    var body: some View {
        let pet = session.activePet
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(vm.lostNear(uid: session.uid, pet: pet).prefix(1), id: \.0.id) { p, km in
                    NavigationLink { PostDetailView(postId: p.id) } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.circle.fill").foregroundStyle(Theme.no).font(.system(size: 22))
                            VStack(alignment: .leading) {
                                Text(t("Lost near you")).font(.system(size: 15, weight: .heavy))
                                Text(p.petName + " · " + Format.kmText(km) + " · " + Format.short(p.at)).font(.system(size: 13))
                            }
                            Spacer()
                            Image(systemName: "chevron.forward")
                        }
                        .padding(12).background(Color(hex: 0xFDECEA)).clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("lost-near")
                }

                Button { vm.filter = "Contest" } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "trophy.fill").foregroundStyle(Color(hex: 0xE8AE00)).font(.system(size: 22))
                        VStack(alignment: .leading) {
                            Text(t("This week's photo contest")).font(.system(size: 15, weight: .heavy))
                            Text(vm.content.contestTheme(arabic: lang.isRTL)).font(.system(size: 13))
                        }
                        Spacer()
                    }
                    .padding(12).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                composer(pet: pet)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) { ForEach(CommunityViewModel.filters, id: \.self) { f in Chip(title: t(f), on: vm.filter == f) { vm.filter = f } } }
                        .padding(.horizontal, 18)
                }
                .padding(.horizontal, -18)
                TextField(t("Filter by breed"), text: $vm.breed).padding(10).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 12))

                if vm.shown.isEmpty { EmptyStateView(icon: "bubble.left.and.bubble.right", title: t("No posts yet"), text: t("Be the first to share.")) }
                ForEach(vm.shown) { p in postCard(p) }
            }
            .padding(.horizontal, 18).padding(.bottom, 30)
        }
        .task { await vm.keepFresh() }
        .onChange(of: pick) { item in
            Task { if let data = try? await item?.loadTransferable(type: Data.self) { await vm.setPhoto(data) } }
        }
        .alert(vm.alert ?? "", isPresented: Binding(get: { vm.alert != nil }, set: { if !$0 { vm.alert = nil } })) { Button(t("OK")) {} }
        .sheet(item: $vm.editing) { p in
            NavigationStack {
                Form {
                    TextField(t("Text"), text: $editText, axis: .vertical).lineLimit(3...8)
                    if p.kind == .sitter || p.kind == .lost { TextField(t("Details"), text: $editDetails, axis: .vertical) }
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(t("Cancel")) { vm.editing = nil } }
                    ToolbarItem(placement: .confirmationAction) { Button(t("Save")) { Task { await vm.saveEdit(p, text: editText, details: editDetails) } } }
                }
            }
            .onAppear { editText = p.text; editDetails = p.details }
        }
        .sheet(isPresented: Binding(get: { vm.likers != nil }, set: { if !$0 { vm.likers = nil } })) {
            LikersSheet(names: vm.likers ?? [])
        }
    }

    @ViewBuilder private func composer(pet: Pet?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(CommunityViewModel.kinds, id: \.kind) { k in
                        Button { vm.kind = k.kind } label: {
                            Label(t(k.label), systemImage: k.icon).font(.system(size: 13, weight: .bold)).padding(.horizontal, 11).frame(height: 34)
                                .background(vm.kind == k.kind ? Theme.ink : Color.white).foregroundStyle(vm.kind == k.kind ? Color.white : Theme.ink)
                                .overlay(Capsule().stroke(Theme.line)).clipShape(Capsule())
                        }
                        .buttonStyle(.plain).accessibilityIdentifier("kind-\(k.kind.rawValue)")
                    }
                }
            }
            TextField(t(vm.kindInfo.hint, ["name": pet?.name ?? ""]), text: $vm.text, axis: .vertical).lineLimit(2...6)
                .accessibilityIdentifier("post-text")
            if vm.kind == .sitter || vm.kind == .lost {
                TextField(vm.kind == .sitter ? t("Dates, area and budget") : t("Where and when you last saw them"), text: $vm.details, axis: .vertical)
                    .padding(10).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 10))
            }
            if vm.kind == .adoption {
                Toggle(t("Free adoption only. No price."), isOn: $vm.freeOk).font(.system(size: 14))
            }
            if let photo = vm.photo {
                PetPhoto(url: photo).frame(height: 160).clipShape(RoundedRectangle(cornerRadius: 12))
            }
            HStack {
                PhotosPicker(selection: $pick, matching: .images) {
                    Label(vm.uploading ? t("Uploading…") : t("Photo"), systemImage: "photo").font(.system(size: 14, weight: .bold))
                }
                Spacer()
                BusyButton(title: t("Post"), busy: vm.busy, disabled: !vm.canPost) {
                    Task { await vm.post(uid: session.uid, ownerName: session.profile?.name ?? "", pet: pet) }
                }
                .frame(width: 110).accessibilityIdentifier("post-send")
            }
        }
        .padding(12).background(Color.white).overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line)).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder private func postCard(_ p: Post) -> some View {
        let mine = p.ownerId == session.uid
        let liked = p.likes.contains(session.uid)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                InitialAvatar(name: p.petName, photo: vm.pets[p.petId]?.photo, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(p.petName).font(.system(size: 15, weight: .bold))
                    Text(p.ownerName + " · " + Format.short(p.at) + (p.edited ? " · " + t("edited") : "")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                Spacer()
                if p.kind != .moment {
                    Text(t(Post.kindLabel[p.kind] ?? "")).font(.system(size: 11, weight: .bold)).padding(.horizontal, 8).padding(.vertical, 4)
                        .background(p.kind == .lost ? Color(hex: 0xFDECEA) : Theme.honeySoft).clipShape(Capsule())
                }
                Menu {
                    Button { Links.share(p.petName + ": " + p.text) } label: { Label(t("Share"), systemImage: "square.and.arrow.up") }
                    if mine {
                        Button { vm.editing = p } label: { Label(t("Edit"), systemImage: "pencil") }
                        if p.kind == .lost || p.kind == .adoption || p.kind == .sitter {
                            Button { Task { await vm.setResolved(p) } } label: {
                                Label(p.resolved ? t("Mark as open") : (p.kind == .lost ? t("Mark as found") : t("Mark as done")), systemImage: "checkmark.circle")
                            }
                        }
                        Button(role: .destructive) { Task { await vm.delete(p) } } label: { Label(t("Delete"), systemImage: "trash") }
                    }
                } label: { Image(systemName: "ellipsis").frame(width: 32, height: 32) }
            }
            if p.resolved {
                Text(p.kind == .lost ? t("Found") : t("Done")).font(.system(size: 12, weight: .heavy)).foregroundStyle(Theme.ok)
            }
            NavigationLink { PostDetailView(postId: p.id) } label: {
                VStack(alignment: .leading, spacing: 8) {
                    if !p.text.isEmpty { Text(p.text).font(.system(size: 15)).multilineTextAlignment(.leading) }
                    if !p.details.isEmpty { Text(p.details).font(.system(size: 14)).foregroundStyle(Theme.muted) }
                    if let photo = p.photo {
                        PetPhoto(url: photo).aspectRatio(1, contentMode: .fill).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
            .buttonStyle(.plain)
            HStack(spacing: 16) {
                Button { Task { await vm.toggleLike(p, uid: session.uid) } } label: {
                    Image(systemName: liked ? "heart.fill" : "heart").foregroundStyle(liked ? Theme.no : Theme.ink)
                }
                .buttonStyle(.plain).accessibilityIdentifier("like-\(p.id)")
                Button { Task { await vm.showLikers(p) } } label: { Text("\(p.likes.count)") }.buttonStyle(.plain).disabled(p.likes.isEmpty)
                NavigationLink { PostDetailView(postId: p.id) } label: { Label("\(p.commentCount)", systemImage: "bubble.left") }.buttonStyle(.plain)
                Spacer()
            }
            .font(.system(size: 15, weight: .semibold))
        }
        .padding(12).background(Color.white).overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line)).clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct LikersSheet: View {
    let names: [String]
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List(names, id: \.self) { n in Text(n) }
                .navigationTitle(t("Liked by"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button(t("Done")) { dismiss() } } }
        }
        .presentationDetents([.medium])
    }
}

struct PostDetailView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm: PostViewModel
    init(postId: String) { _vm = StateObject(wrappedValue: PostViewModel(postId: postId)) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let p = vm.post {
                        HStack {
                            Text(p.petName).font(.system(size: 18, weight: .heavy))
                            Text(p.ownerName + " · " + Format.short(p.at)).font(.system(size: 13)).foregroundStyle(Theme.muted)
                        }
                        if !p.text.isEmpty { Text(p.text).font(.system(size: 16)) }
                        if !p.details.isEmpty { Text(p.details).font(.system(size: 14)).foregroundStyle(Theme.muted) }
                        if let photo = p.photo { PetPhoto(url: photo).aspectRatio(1, contentMode: .fill).clipShape(RoundedRectangle(cornerRadius: 14)) }
                        HStack(spacing: 14) {
                            Button { Task { await vm.toggleLike(uid: session.uid) } } label: {
                                Image(systemName: p.likes.contains(session.uid) ? "heart.fill" : "heart").foregroundStyle(p.likes.contains(session.uid) ? Theme.no : Theme.ink)
                            }
                            Button("\(p.likes.count)") { Task { await vm.showLikers() } }.disabled(p.likes.isEmpty)
                            Button { Links.share(p.petName + ": " + p.text) } label: { Image(systemName: "square.and.arrow.up") }
                        }
                        .buttonStyle(.plain).font(.system(size: 16, weight: .semibold))
                        Divider()
                        Text(t("Comments")).font(.system(size: 17, weight: .heavy))
                        if vm.rows.isEmpty { Text(t("No comments yet.")).foregroundStyle(Theme.muted) }
                        ForEach(vm.rows) { row in commentRow(row) }
                    } else {
                        ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                    }
                }
                .padding(18)
            }
            VStack(spacing: 6) {
                if let r = vm.replyTo {
                    HStack {
                        Text(t("Replying to {name}", ["name": r.ownerName])).font(.system(size: 13)).foregroundStyle(Theme.muted)
                        Spacer()
                        Button { vm.replyTo = nil } label: { Image(systemName: "xmark") }
                    }
                }
                HStack {
                    TextField(t("Write a comment"), text: $vm.text, axis: .vertical).lineLimit(1...4).accessibilityIdentifier("comment-text")
                    Button { Task { await vm.send() } } label: { Image(systemName: "paperplane.fill") }
                        .disabled(vm.busy || vm.text.trimmingCharacters(in: .whitespaces).isEmpty).accessibilityIdentifier("comment-send")
                }
                .padding(10).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
        }
        .navigationTitle(t("Post"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await vm.keepFresh() }
        .alert(vm.alert ?? "", isPresented: Binding(get: { vm.alert != nil }, set: { if !$0 { vm.alert = nil } })) { Button(t("OK")) {} }
        .sheet(isPresented: Binding(get: { vm.likers != nil }, set: { if !$0 { vm.likers = nil } })) { LikersSheet(names: vm.likers ?? []) }
        .alert(t("Edit comment"), isPresented: Binding(get: { vm.editing != nil }, set: { if !$0 { vm.editing = nil } })) {
            TextField("", text: $vm.editText)
            Button(t("Cancel"), role: .cancel) { vm.editing = nil }
            Button(t("Save")) { Task { await vm.saveEdit() } }
        }
    }

    @ViewBuilder private func commentRow(_ row: PostViewModel.Row) -> some View {
        let c = row.comment
        let liked = c.likes.contains(session.uid)
        HStack(alignment: .top, spacing: 10) {
            InitialAvatar(name: c.ownerName, size: row.depth == 0 ? 34 : 28)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(c.ownerName).font(.system(size: 14, weight: .bold))
                    if c.isVet {
                        Text(t("Vet")).font(.system(size: 11, weight: .heavy)).foregroundStyle(.white).padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Theme.ok).clipShape(Capsule())
                    }
                    Text(Format.short(c.at) + (c.edited ? " · " + t("edited") : "")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                Text(c.text).font(.system(size: 14))
                HStack(spacing: 14) {
                    Button { Task { await vm.like(c, uid: session.uid) } } label: {
                        Label("\(c.likes.count)", systemImage: liked ? "heart.fill" : "heart").foregroundStyle(liked ? Theme.no : Theme.muted)
                    }
                    if row.depth == 0 { Button(t("Reply")) { vm.replyTo = c } }
                    if c.ownerId == session.uid { Button(t("Edit")) { vm.editText = c.text; vm.editing = c } }
                    if vm.canDelete(c, uid: session.uid) { Button(t("Delete"), role: .destructive) { Task { await vm.delete(c) } } }
                }
                .buttonStyle(.plain).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
            }
            Spacer()
        }
        .padding(.leading, row.depth == 0 ? 0 : 40)
    }
}
