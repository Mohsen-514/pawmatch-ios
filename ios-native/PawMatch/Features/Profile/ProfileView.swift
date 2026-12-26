import PhotosUI
import SwiftUI

@MainActor
final class ProfileViewModel: ObservableObject {
    enum Mode { case owner, provider }
    @Published var mode: Mode = .owner
    @Published var askSignOut = false
    @Published var askDelete = false
    @Published var askRemovePet = false
    @Published var removePhoto: String?
    @Published var editMe = false
    @Published var name = ""
    @Published var city = ""
    @Published var alert: String?
    @Published private(set) var upcoming = 0
    @Published private(set) var receipts: [Payment] = []
    @Published private(set) var business: Business?
    @Published private(set) var matches = 0
    @Published private(set) var busy = false

    private let app: AppEnvironment
    private let explore: ExploreEnvironment
    init(app: AppEnvironment = .shared, explore: ExploreEnvironment = .shared) { self.app = app; self.explore = explore }

    static func completion(_ pet: Pet, city: String) -> Int {
        let fields: [Bool] = [pet.photo != nil, !pet.about.isEmpty, !pet.breed.isEmpty && pet.breed != pet.species, !pet.tags.isEmpty,
                              pet.prompts.count == 2, !city.isEmpty, pet.weightKg != nil, pet.favActivity != nil, pet.favFood != nil, pet.lat != nil]
        return Int((Double(fields.filter { $0 }.count) / Double(fields.count) * 100).rounded())
    }
    static func incomplete(_ pet: Pet) -> Bool { pet.photo == nil || pet.weightKg == nil || pet.favActivity == nil || pet.favFood == nil }

    func load(uid: String) async {
        guard !uid.isEmpty else { return }
        let now = Format.nowMs()
        upcoming = ((try? await explore.bookings.mine(uid: uid)) ?? []).filter { $0.status == "booked" && $0.start >= now }.count
        receipts = (try? await explore.plans.payments()) ?? []
        business = (try? await explore.businesses.mine(uid: uid)) ?? nil
        matches = ((try? await app.chats.myMatches()) ?? []).count
    }

    func setMainPhoto(_ data: Data, pet: Pet, session: SessionStore) async {
        guard let jpeg = ImageTools.preparedJPEG(from: data) else { return }
        busy = true
        defer { busy = false }
        do {
            let url = try await app.photos.upload(jpeg: jpeg)
            try await app.pets.setPhotos(petId: pet.id, photo: url, photos: pet.photos)
            await session.reload()
        } catch { alert = t("Upload failed") }
    }

    func addPhoto(_ data: Data, pet: Pet, session: SessionStore) async {
        guard pet.photos.count < 5 else { alert = t("5 extra photos at most"); return }
        guard let jpeg = ImageTools.preparedJPEG(from: data) else { return }
        busy = true
        defer { busy = false }
        do {
            let url = try await app.photos.upload(jpeg: jpeg)
            try await app.pets.setPhotos(petId: pet.id, photo: pet.photo, photos: pet.photos + [url])
            await session.reload()
        } catch { alert = t("Upload failed") }
    }

    func remove(photo: String, pet: Pet, session: SessionStore) async {
        do { try await app.pets.setPhotos(petId: pet.id, photo: pet.photo, photos: pet.photos.filter { $0 != photo }); await session.reload() }
        catch { alert = t("Not saved") }
    }

    func removePet(_ pet: Pet, session: SessionStore) async {
        guard session.pets.count > 1 else { alert = t("You need at least one pet profile."); return }
        do { try await app.pets.delete(petId: pet.id); session.activePetId = nil; await session.reload() }
        catch { alert = t("Not saved") }
    }

    var nameError: String? { Validation.name(name, max: 40) }
    var cityError: String? { city.isEmpty ? nil : Validation.text(city, min: 3, max: 60) }

    func saveDetails(uid: String, session: SessionStore) async {
        guard nameError == nil, cityError == nil else { return }
        do {
            try await app.profiles.saveBasics(uid: uid, name: name.trimmingCharacters(in: .whitespaces), city: city.trimmingCharacters(in: .whitespaces))
            await session.reload()
            editMe = false
        } catch { alert = t("Check your internet and try again.") }
    }

    func delete(session: SessionStore) async {
        do { try await session.deleteAccount() }
        catch { alert = t("Something went wrong. Please try again.") }
    }
}

struct ProfileView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = ProfileViewModel()
    @State private var addPet = false
    @State private var plans = false
    @State private var editPet: Pet?
    @State private var mainPick: PhotosPickerItem?
    @State private var extraPick: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let pet = session.activePet { content(pet) } else { providerContent }
            }
            .navigationTitle(t("Profile"))
            .navigationBarTitleDisplayMode(.inline)
            .task { await vm.load(uid: session.uid) }
            .refreshable { await session.reload(); await vm.load(uid: session.uid) }
            .sheet(isPresented: $addPet) { AddPetView(closable: true) }
            .sheet(item: $editPet) { p in PetEditView(pet: p) }
            .fullScreenCover(isPresented: $plans, onDismiss: { Task { await vm.load(uid: session.uid) } }) { PlansView() }
            .sheet(isPresented: $vm.editMe) { detailsSheet }
            .onChange(of: mainPick) { item in
                guard let pet = session.activePet else { return }
                Task { if let d = try? await item?.loadTransferable(type: Data.self) { await vm.setMainPhoto(d, pet: pet, session: session) } }
            }
            .onChange(of: extraPick) { item in
                guard let pet = session.activePet else { return }
                Task { if let d = try? await item?.loadTransferable(type: Data.self) { await vm.addPhoto(d, pet: pet, session: session) } }
            }
            .alert(vm.alert ?? "", isPresented: Binding(get: { vm.alert != nil }, set: { if !$0 { vm.alert = nil } })) { Button(t("OK")) {} }
            .confirmationDialog(t("Remove this photo?"), isPresented: Binding(get: { vm.removePhoto != nil }, set: { if !$0 { vm.removePhoto = nil } }), titleVisibility: .visible) {
                Button(t("Remove"), role: .destructive) {
                    if let ph = vm.removePhoto, let pet = session.activePet { Task { await vm.remove(photo: ph, pet: pet, session: session) } }
                }
            }
            .confirmationDialog(t("Sign out?"), isPresented: $vm.askSignOut, titleVisibility: .visible) {
                Button(t("Sign out"), role: .destructive) { Task { await session.signOut() } }
            }
            .confirmationDialog(t("Remove {name}?", ["name": session.activePet?.name ?? ""]), isPresented: $vm.askRemovePet, titleVisibility: .visible) {
                Button(t("Remove"), role: .destructive) { if let p = session.activePet { Task { await vm.removePet(p, session: session) } } }
            } message: { Text(t("Their profile will be deleted.")) }
            .confirmationDialog(t("Delete your account?"), isPresented: $vm.askDelete, titleVisibility: .visible) {
                Button(t("Delete"), role: .destructive) { Task { await vm.delete(session: session) } }
            } message: {
                Text(t("This deletes your profile, your pets, your likes, posts and bookings, and closes your chats. It cannot be undone."))
            }
        }
    }

    @ViewBuilder private func content(_ pet: Pet) -> some View {
        let profile = session.profile
        let pct = ProfileViewModel.completion(pet, city: profile?.city ?? "")
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 6) {
                PhotosPicker(selection: $mainPick, matching: .images) {
                    ZStack {
                        PetPhoto(url: pet.photo).frame(width: 114, height: 114).clipShape(Circle())
                        Circle().stroke(Theme.line, lineWidth: 5).frame(width: 128, height: 128)
                        Circle().trim(from: 0, to: CGFloat(pct) / 100).stroke(Theme.honey, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90)).frame(width: 128, height: 128)
                        Text("\(pct)%").font(.system(size: 12, weight: .heavy)).foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 2)
                            .background(Theme.ink).clipShape(Capsule()).offset(y: 66)
                    }
                    .frame(width: 128, height: 140)
                }
                Text("\(pet.name), \(pet.age)").font(.system(size: 28, weight: .heavy)).padding(.top, 8)
                Text([pet.breed, t("with {name}", ["name": profile?.name ?? ""])].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.system(size: 15)).foregroundStyle(Theme.muted)
                HStack(spacing: 8) {
                    Button { editPet = pet } label: { Label(t("Edit profile"), systemImage: "square.and.pencil") }
                        .buttonStyle(.pm(.outline)).accessibilityIdentifier("edit-pet")
                    PhotosPicker(selection: $mainPick, matching: .images) {
                        Label(t("Photo"), systemImage: "photo").font(.system(size: 16, weight: .bold)).frame(maxWidth: .infinity).frame(height: 52)
                            .overlay(Capsule().stroke(Theme.line, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)
            }
            .frame(maxWidth: .infinity)

            sec("MORE PHOTOS")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(pet.photos, id: \.self) { ph in
                        Button { vm.removePhoto = ph } label: {
                            PetPhoto(url: ph).frame(width: 84, height: 105).clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(alignment: .topTrailing) {
                                    Image(systemName: "xmark").font(.system(size: 10, weight: .heavy)).foregroundStyle(.white)
                                        .frame(width: 20, height: 20).background(Color.black.opacity(0.55)).clipShape(Circle()).padding(4)
                                }
                        }
                        .buttonStyle(.plain).accessibilityIdentifier("extra-photo")
                    }
                    if pet.photos.count < 5 {
                        PhotosPicker(selection: $extraPick, matching: .images) {
                            VStack { Text("+").font(.system(size: 28)); Text(t("Add photo")).font(.system(size: 12)) }
                                .foregroundStyle(Theme.muted).frame(width: 84, height: 105)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, style: StrokeStyle(lineWidth: 1.5, dash: [5])))
                        }
                        .accessibilityIdentifier("add-photo")
                    }
                    if vm.busy { ProgressView() }
                }
                .padding(.horizontal, 18)
            }
            .padding(.horizontal, -18)
            Text(t("Up to 5 more photos. Others tap the photo on your card to see them.")).font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.top, 6)

            if ProfileViewModel.incomplete(pet) {
                Button { editPet = pet } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "exclamationmark.circle.fill").font(.system(size: 24)).foregroundStyle(Theme.no)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t("Complete {name}'s profile", ["name": pet.name])).font(.system(size: 16, weight: .bold))
                            Text(t("Add a photo, weight and favourites so others can find {name}.", ["name": pet.name])).font(.system(size: 14))
                        }
                        Spacer()
                        Image(systemName: "chevron.forward")
                    }
                    .padding(16).background(Color(hex: 0xFFF1F1)).overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.no, lineWidth: 1.5))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(.plain).padding(.top, 22).accessibilityIdentifier("complete-profile")
            }

            Button { plans = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: profile?.isGold == true ? "star.fill" : "star").font(.system(size: 26))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(profile?.tier == "premium" ? t("Premium") : profile?.tier == "gold" ? t("Gold") : t("Silver (free)")).font(.system(size: 16, weight: .bold))
                        Text(profile?.isGold == true && profile?.tierUntil != nil
                             ? t("Active until {date}", ["date": Format.date(profile?.tierUntil ?? 0)])
                             : t("Get Gold to start chats and see who liked you")).font(.system(size: 14))
                    }
                    Spacer()
                    Image(systemName: "chevron.forward")
                }
                .padding(16).background(profile?.isGold == true ? Theme.honey : Theme.honeySoft)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.honey, lineWidth: 1.5)).clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(.plain).padding(.top, 22).accessibilityIdentifier("plan-card")

            if !vm.receipts.isEmpty {
                sec("RECEIPTS")
                ForEach(vm.receipts.prefix(5)) { r in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(t(r.title)).font(.system(size: 15, weight: .bold))
                            Text(r.id + " · " + t(r.method) + " · " + Format.date(r.at)).font(.system(size: 12)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Text(t("{price} EGP", ["price": String(r.total)])).font(.system(size: 15, weight: .bold))
                    }
                    .padding(.vertical, 8)
                    Divider()
                }
                Text(t("Demo payments: nothing was charged.")).font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.top, 6)
            }

            HStack(spacing: 0) {
                ForEach([(ProfileViewModel.Mode.owner, "Owner"), (.provider, "Service provider")], id: \.1) { m, l in
                    Button { vm.mode = m } label: {
                        Text(t(l)).font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(vm.mode == m ? Color.white : .clear).clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4).background(Theme.soft).clipShape(Capsule()).padding(.top, 22)

            if vm.mode == .owner { ownerPart(pet) } else { providerPart }

            sec("Settings")
            HStack {
                Label(t("Language"), systemImage: "globe")
                Spacer()
                LanguagePicker()
            }
            .padding(.vertical, 8)
            Divider()
            row("calendar", t("My appointments")) { AnyView(BookingsView()) }
            row("person.text.rectangle", session.profile?.ownerOn == true ? t("My owner profile") : t("Make my owner profile (optional)")) {
                AnyView(OwnerEditView(profile: session.profile))
            }
            actionRow("person", t("My details")) { vm.name = profile?.name ?? ""; vm.city = profile?.city ?? ""; vm.editMe = true }
            row("bell", t("Notifications")) { AnyView(NotificationsView()) }
            actionRow("checkmark.shield", t("Safety tips")) {
                vm.alert = t("Meet in public parks first, keep pets on a leash, and check vaccination records before playdates. PawMatch is not for breeding or selling animals.")
            }
            actionRow("rectangle.portrait.and.arrow.right", t("Sign out")) { vm.askSignOut = true }
            actionRow("trash", t("Remove {name}", ["name": pet.name])) {
                if session.pets.count == 1 { vm.alert = t("You need at least one pet profile.") } else { vm.askRemovePet = true }
            }
            actionRow("xmark.circle", t("Delete my account")) { vm.askDelete = true }
            Text("PawMatch \(Config.appVersion) · Swift").font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.top, 14)
        }
        .padding(.horizontal, 18).padding(.bottom, 40)
    }

    /// 1.6.2: a service provider account with no pet yet.
    private var providerContent: some View {
        let name = session.profile?.name ?? ""
        return VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 6) {
                InitialAvatar(name: name.isEmpty ? "?" : name, size: 96)
                Text(name.isEmpty ? t("Service provider") : name).font(.system(size: 26, weight: .heavy)).padding(.top, 8)
                Text(t("Service provider account") + " · " + (session.user?.email ?? "")).font(.system(size: 14)).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity).padding(.top, 8)
            sec("Settings")
            HStack { Label(t("Language"), systemImage: "globe"); Spacer(); LanguagePicker() }.padding(.vertical, 8)
            Divider()
            row("storefront", t("My business")) { AnyView(MyBusinessView()) }
            actionRow("pawprint", t("Add a pet (optional)")) { addPet = true }
            actionRow("person", t("My details")) { vm.name = session.profile?.name ?? ""; vm.city = session.profile?.city ?? ""; vm.editMe = true }
            actionRow("rectangle.portrait.and.arrow.right", t("Sign out")) { vm.askSignOut = true }
            actionRow("xmark.circle", t("Delete my account")) { vm.askDelete = true }
            Text("PawMatch \(Config.appVersion) · Swift").font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.top, 14)
        }
        .padding(.horizontal, 18).padding(.bottom, 40)
    }

    @ViewBuilder private func ownerPart(_ pet: Pet) -> some View {
        sec("My pets")
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(session.pets) { p in
                    Button { session.activePetId = p.id } label: {
                        VStack(spacing: 4) {
                            PetPhoto(url: p.photo).frame(width: 76, height: 76).clipShape(Circle()).padding(3)
                                .overlay(Circle().stroke(p.id == pet.id ? Theme.honey : .clear, lineWidth: 3))
                            Text(p.name).font(.system(size: 13, weight: .bold))
                            Text(p.id == pet.id ? t("Swiping as") : t("Switch")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                        }
                        .frame(width: 96)
                    }
                    .buttonStyle(.plain)
                }
                Button { addPet = true } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "plus").font(.system(size: 26)).frame(width: 82, height: 82)
                            .overlay(Circle().stroke(Theme.line, style: StrokeStyle(lineWidth: 2, dash: [5])))
                        Text(t("Add pet")).font(.system(size: 13, weight: .bold))
                    }
                    .frame(width: 96)
                }
                .buttonStyle(.plain)
            }
        }
        NavigationLink { BookingsView() } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar").font(.system(size: 22))
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("My appointments")).font(.system(size: 16, weight: .bold))
                    Text(vm.upcoming > 0 ? t("{n} booked · reminders on", ["n": String(vm.upcoming)]) : t("Grooming, vet visits and walks you book")).font(.system(size: 14))
                }
                Spacer()
                Image(systemName: "chevron.forward")
            }
            .padding(16).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain).padding(.top, 22).accessibilityIdentifier("my-appointments")
        sec("Your stats")
        HStack(spacing: 10) {
            ForEach([(vm.matches, t("Matches")), (session.pets.count, t("Pets")), (vm.upcoming, t("Upcoming"))], id: \.1) { n, l in
                VStack { Text("\(n)").font(.system(size: 26, weight: .heavy)); Text(l).font(.system(size: 14)).foregroundStyle(Theme.muted) }
                    .frame(maxWidth: .infinity).padding(14).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 18))
            }
        }
    }

    static func bizState(_ b: Business) -> String {
        if !b.reviewed { return t("Under review") + "." }
        if b.liveUntil > Format.nowMs() { return t("Live until {date}.", ["date": Format.date(b.liveUntil)]) }
        return t("Hidden: choose a plan to show it again.")
    }

    private var providerPart: some View {
        VStack(alignment: .leading, spacing: 10) {
            let b = vm.business
            Text(b?.name ?? t("List your pet business")).font(.system(size: 22, weight: .heavy))
            Group {
                if let b {
                    Text(t(b.type) + " · " + b.area + ". " + Self.bizState(b))
                } else {
                    Text(t("Vets, groomers, pet shops, walkers, trainers and boarding: get found by pet owners in Egypt. Free for 2 months."))
                }
            }
            .font(.system(size: 16))
            NavigationLink { MyBusinessView() } label: {
                Label(b == nil ? t("List my business") : t("Manage my business"), systemImage: "storefront")
                    .font(.system(size: 16, weight: .bold)).frame(maxWidth: .infinity).frame(height: 52).background(Theme.honey).clipShape(Capsule())
            }
            .buttonStyle(.plain).accessibilityIdentifier("my-business")
        }
        .padding(22).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 22)).padding(.top, 16)
    }

    private var detailsSheet: some View {
        NavigationStack {
            Form {
                Section(t("Name")) {
                    TextField("", text: $vm.name)
                    if !vm.name.isEmpty, let e = vm.nameError { FieldError(text: e) }
                }
                Section(t("City / area")) {
                    TextField("", text: $vm.city).accessibilityIdentifier("details-city")
                    if !vm.city.isEmpty, let e = vm.cityError { FieldError(text: e) }
                }
                Section { Text(session.user?.email ?? "").foregroundStyle(Theme.muted) }
            }
            .navigationTitle(t("My details"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(t("Cancel")) { vm.editMe = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(t("Save")) { Task { await vm.saveDetails(uid: session.uid, session: session) } }
                        .disabled(vm.nameError != nil || vm.cityError != nil).accessibilityIdentifier("details-save")
                }
            }
        }
    }

    private func sec(_ s: String) -> some View {
        Text(t(s)).font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.muted).padding(.top, 22).padding(.bottom, 8)
    }
    private func row(_ icon: String, _ label: String, dest: @escaping () -> AnyView) -> some View {
        NavigationLink { dest() } label: { rowLabel(icon, label) }.buttonStyle(.plain)
    }
    private func actionRow(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { rowLabel(icon, label) }.buttonStyle(.plain)
    }
    private func rowLabel(_ icon: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: icon).frame(width: 24)
                Text(label).font(.system(size: 16))
                Spacer()
                Image(systemName: "chevron.forward").foregroundStyle(Theme.muted)
            }
            .padding(.vertical, 12).contentShape(Rectangle())
            Divider()
        }
    }
}
