import PhotosUI
import SwiftUI

struct OwnerProfileView: View {
    let ownerId: String
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm = OwnerProfileViewModel()
    @State private var askBlock = false
    @State private var askReport = false
    @State private var openChat = false

    var body: some View {
        Group {
            switch vm.state {
            case .loading: ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            case .hidden: EmptyStateView(icon: "lock", title: t("This profile is private"), text: t("The owner chose who can see it."))
            case .shown(let o): content(o)
            }
        }
        .navigationTitle(vm.state.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await vm.load(id: ownerId) }
        .onChange(of: vm.blocked) { if $0 { dismiss() } }
    }

    private func content(_ o: OwnerProfile) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                VStack(spacing: 6) {
                    InitialAvatar(name: o.name, photo: o.photo, size: 96)
                    Text(o.name).font(.system(size: 24, weight: .heavy))
                    HStack(spacing: 8) {
                        if o.verified { VerifiedBadge() }
                        if !o.city.isEmpty { Text(o.city).foregroundStyle(Theme.muted) }
                    }
                    Text(t("On PawMatch since {year}", ["year": String(Calendar.current.component(.year, from: Date(timeIntervalSince1970: o.joined / 1000)))]))
                        .font(.system(size: 13)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)

                if !o.bio.isEmpty || !o.experience.isEmpty {
                    SectionTitle(text: t("About {name}", ["name": o.name]))
                    if !o.bio.isEmpty { Text(o.bio).font(.system(size: 16)) }
                    if !o.experience.isEmpty { Text(o.experience).foregroundStyle(Theme.muted) }
                }

                SectionTitle(text: t("{name}'s pets", ["name": o.name]))
                ForEach(o.pets) { p in
                    HStack(spacing: 12) {
                        PetPhoto(url: p.photo).frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 14))
                        VStack(alignment: .leading) {
                            Text(p.name).font(.system(size: 16, weight: .bold))
                            Text([p.breed.isEmpty ? t(p.species) : p.breed, Format.age(p.age)].joined(separator: " · "))
                                .font(.system(size: 13)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                    }
                    .padding(10).overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
                }

                Label(t("PawMatch never shows phone numbers or addresses. Talk inside the app until you agree to meet."), systemImage: "lock")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.top, 10)

                if o.id != session.uid {
                    Button(t("Send a message")) { openChat = true }.buttonStyle(.pm(.honey)).disabled(o.match == nil)
                        .opacity(o.match == nil ? 0.4 : 1).padding(.top, 10).accessibilityIdentifier("owner-message")
                    if o.match == nil {
                        Text(t("You can message after your pets match.")).font(.system(size: 12)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
                    }
                    HStack(spacing: 10) {
                        Button(t("Report")) { askReport = true }.buttonStyle(.pm(.outline)).accessibilityIdentifier("owner-report")
                        Button(t("Block")) { askBlock = true }.buttonStyle(.pm(.outline)).accessibilityIdentifier("owner-block")
                    }
                    if vm.reported { Text(t("We received your report.")).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.ok) }
                    if let e = vm.error { Text(e).foregroundStyle(Theme.no) }
                }
            }
            .padding(22)
        }
        .navigationDestination(isPresented: $openChat) { if let m = o.match { ChatView(matchId: m) } }
        .confirmationDialog(t("Block {name}?", ["name": o.name]), isPresented: $askBlock, titleVisibility: .visible) {
            Button(t("Block"), role: .destructive) { Task { await vm.block(id: o.id) } }
            Button(t("Cancel"), role: .cancel) {}
        } message: {
            Text(t("You will not see each other on PawMatch, and your chats with {name} will close.", ["name": o.name]))
        }
        .confirmationDialog(t("Report {name}", ["name": o.name]), isPresented: $askReport, titleVisibility: .visible) {
            ForEach(["Rude or harassing", "Fake profile", "Asked for money or to sell an animal", "Shared private details", "Something else"], id: \.self) { r in
                Button(t(r)) { Task { await vm.report(reporter: session.uid, id: o.id, reason: r) } }
            }
            Button(t("Cancel"), role: .cancel) {}
        }
    }
}

private extension OwnerProfileViewModel.State {
    var name: String { if case .shown(let o) = self { return o.name }; return "" }
}

/// Edit my owner profile.
struct OwnerEditView: View {
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm: OwnerEditViewModel
    @State private var pick: PhotosPickerItem?

    init(profile: UserProfile?) { _vm = StateObject(wrappedValue: OwnerEditViewModel(profile: profile)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                VStack(spacing: 6) {
                    PhotosPicker(selection: $pick, matching: .images) {
                        InitialAvatar(name: vm.name, photo: vm.photo, size: 92)
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "camera.fill").font(.system(size: 13)).frame(width: 30, height: 30).background(Theme.honey).clipShape(Circle())
                            }
                            .overlay { if vm.uploading { ProgressView() } }
                    }
                    Text(vm.photo == nil ? t("Add a photo (optional)") : t("Tap to change your photo")).font(.system(size: 13)).foregroundStyle(Theme.muted)
                    if vm.photo != nil { Button(t("Remove photo"), role: .destructive) { vm.removePhoto() }.font(.system(size: 13, weight: .semibold)) }
                }
                .frame(maxWidth: .infinity)

                SectionTitle(text: t("Name people see"))
                PMField(placeholder: t("Sara"), text: $vm.name); FieldError(text: vm.err("name"))
                SectionTitle(text: t("A short bio about you"))
                TextField(t("I love cats, and Luna has been with me since she was a kitten."), text: $vm.bio, axis: .vertical)
                    .lineLimit(3...6).padding(14).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 14))
                Text("\(vm.bio.count)/300").font(.system(size: 12)).foregroundStyle(Theme.muted)
                FieldError(text: vm.err("bio"))
                SectionTitle(text: t("Area"))
                PMField(placeholder: t("Maadi, Cairo"), text: $vm.city); FieldError(text: vm.err("city"))
                SectionTitle(text: t("Your experience with animals"))
                PMField(placeholder: t("6 years with cats"), text: $vm.experience); FieldError(text: vm.err("exp"))

                HStack(spacing: 12) {
                    Image(systemName: vm.verified ? "checkmark.seal.fill" : "checkmark.shield").font(.system(size: 22)).foregroundStyle(vm.verified ? Theme.ok : Theme.ink)
                    VStack(alignment: .leading) {
                        Text(vm.verified ? t("Your account is verified") : t("Verify your account")).font(.system(size: 16, weight: .bold))
                        Text(t("With your mobile number. The number itself is never shown to anyone.")).font(.system(size: 13)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    if !vm.verified { Text(t("Coming soon")).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.muted).padding(.horizontal, 10).padding(.vertical, 5).background(Theme.soft).clipShape(Capsule()) }
                }
                .padding(14).overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.line)).padding(.top, 16)

                SectionTitle(text: t("Who can see this profile?"))
                ForEach(OwnerVisibility.allCases) { v in
                    Button { vm.visibility = v } label: {
                        HStack(spacing: 12) {
                            Image(systemName: vm.visibility == v ? "largecircle.fill.circle" : "circle").font(.system(size: 20))
                            VStack(alignment: .leading) {
                                Text(t(v.title)).font(.system(size: 16, weight: .bold))
                                Text(t(v.subtitle)).font(.system(size: 13)).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(vm.visibility == v ? Theme.honeySoft : .clear)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(vm.visibility == v ? Theme.ink : Theme.line, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("owner-vis-\(v.rawValue)")
                }
                Text(t("PawMatch never shows phone numbers or addresses.")).font(.system(size: 12)).foregroundStyle(Theme.muted)

                if let e = vm.error { Text(e).foregroundStyle(Theme.no).font(.system(size: 14, weight: .semibold)) }
                BusyButton(title: t("Save"), kind: .honey, busy: vm.busy) {
                    Task { if await vm.save() { await session.reload(); dismiss() } }
                }
                .padding(.top, 14).accessibilityIdentifier("owner-save")
            }
            .padding(22)
        }
        .navigationTitle(t("Your owner profile"))
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: pick) { item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) { await vm.setPhoto(data: data) }
                pick = nil
            }
        }
    }
}

/// Optional last step after the first pet profile. "Skip for now" is always there.
struct OwnerIntroView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var edit = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(t("Last step")).foregroundStyle(Theme.muted)
                            Spacer()
                            Text(t("Optional")).font(.system(size: 12, weight: .bold)).padding(.horizontal, 10).padding(.vertical, 4)
                                .background(Theme.honeySoft).clipShape(Capsule())
                        }
                        Text(t("Introduce yourself")).font(.system(size: 30, weight: .heavy)).padding(.top, 14)
                        Text(t("A short profile about you as the pet owner helps people feel safe before they contact you."))
                            .font(.system(size: 15)).foregroundStyle(Theme.muted).padding(.top, 8)
                        point("checkmark.shield", t("More trust."), t("People know who is behind the pet, so they reach out with confidence."))
                        point("eye", t("You are in control."), t("Show it to everyone, only after a match, or to nobody."))
                        point("lock", t("No private details."), t("No phone number and no address, only what you want to say."))
                        let name = session.profile?.name ?? ""
                        HStack(spacing: 12) {
                            InitialAvatar(name: name, size: 46)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(session.activePet.map { t("{owner} · {pet}'s human", ["owner": name, "pet": $0.name]) } ?? name)
                                    .font(.system(size: 16, weight: .bold)).lineLimit(1)
                                Text(session.profile?.city ?? "").font(.system(size: 13)).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                        }
                        .padding(14).overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line)).padding(.top, 26)
                        Text(t("This is how your profile looks to others")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity).padding(.top, 6)
                    }
                    .padding(22)
                }
                VStack(spacing: 6) {
                    Button(t("Make my profile")) { edit = true }.buttonStyle(.pm(.honey)).accessibilityIdentifier("owner-intro-make")
                    Button(t("Skip for now")) { session.showOwnerIntro = false }.buttonStyle(.pm(.ghost)).accessibilityIdentifier("owner-intro-skip")
                    Text(t("You can do it any time from Profile.")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                .padding(22).padding(.top, -14)
            }
            .navigationDestination(isPresented: $edit) { OwnerEditView(profile: session.profile) }
            .onChange(of: session.profile?.ownerOn) { on in if on == true { session.showOwnerIntro = false } }
        }
    }

    private func point(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).frame(width: 40, height: 40).background(Theme.soft).clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .bold))
                Text(text).foregroundStyle(Theme.muted)
            }
        }
        .padding(.top, 18)
    }
}
