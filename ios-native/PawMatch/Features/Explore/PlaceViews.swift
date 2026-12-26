import PhotosUI
import SwiftUI

struct PlaceDetailView: View {
    @EnvironmentObject private var session: SessionStore
    @EnvironmentObject private var lang: L10n
    @StateObject private var vm: PlaceViewModel
    @ObservedObject private var saved = SavedPlaces.shared

    init(id: String) { _vm = StateObject(wrappedValue: PlaceViewModel(id: id)) }

    var body: some View {
        ScrollView {
            if let d = vm.place {
                VStack(alignment: .leading, spacing: 10) {
                    Group { if let p = d.photo { PetPhoto(url: p) } else { PlaceArt(kind: d.kind) } }
                        .frame(height: 200).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 20))
                    Label(t(d.tag), systemImage: d.icon).font(.system(size: 13, weight: .semibold))
                    Text(d.name).font(.system(size: 26, weight: .heavy))
                    Text(t(d.area) + (d.address.isEmpty ? "" : " · " + d.address)).foregroundStyle(Theme.muted)
                    Text(d.is24 ? t("Open 24/7") : t(d.hours)).font(.system(size: 15, weight: .semibold)).foregroundStyle(d.is24 ? Theme.ok : Theme.ink)
                    if let note = lang.isRTL ? (d.noteAr ?? d.note) : d.note { Text(note).font(.system(size: 15)) }
                    if d.homeVisits { Pill(icon: "house", text: t("Home visits")) }

                    HStack(spacing: 8) {
                        Button { Links.maps(query: d.name + " " + d.address) } label: { Label(t("Directions"), systemImage: "arrow.triangle.turn.up.right.diamond") }
                            .buttonStyle(.pm(.ink))
                        if let phone = d.phone {
                            Button { Links.call(phone) } label: { Label(t("Call"), systemImage: "phone") }.buttonStyle(.pm(.outline))
                            Button { Links.whatsApp(phone) } label: { Image(systemName: "message") }.buttonStyle(.pm(.outline)).frame(width: 60)
                        }
                    }
                    Button { saved.toggle(d.id) } label: {
                        Label(saved.has(d.id) ? t("Saved") : t("Save"), systemImage: saved.has(d.id) ? "bookmark.fill" : "bookmark")
                    }
                    .buttonStyle(.pm(.ghost))

                    if vm.isPlace { goingSection }
                    ReviewsSection(targetId: d.id)
                    Text(t("From public sources, checked {date}. Call before you go.", ["date": ExploreContent.shared.checked]))
                        .font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                .padding(18)
            } else {
                EmptyStateView(icon: "mappin.slash", title: t("Place not found"))
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await vm.load() }
    }

    private var goingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("Who's going today")).font(.system(size: 20, weight: .heavy)).padding(.top, 12)
            Text(vm.total == 0 ? t("No one has said they're going yet.") : t("{n} pets going today", ["n": String(vm.total)]))
                .foregroundStyle(Theme.muted)
            ForEach(vm.bySlot, id: \.0) { slot, list in
                HStack {
                    Text(slot).font(.system(size: 14, weight: .bold)).frame(width: 60, alignment: .leading)
                    Text(list.map { "\($0.n) " + t($0.species) }.joined(separator: " · ")).font(.system(size: 14))
                }
            }
            if let mine = vm.mine {
                HStack {
                    Text(t("You're going at {time}", ["time": mine.slot])).font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Button(t("Cancel")) { Task { await vm.cancel() } }
                }
                .padding(12).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 14))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) { ForEach(PlaceViewModel.slots, id: \.self) { s in Chip(title: s, on: vm.slot == s) { vm.slot = s } } }
                }
                BusyButton(title: t("I'm going"), kind: .honey, busy: vm.busy, disabled: session.activePet == nil) {
                    Task { await vm.checkIn(species: session.activePet?.species ?? "Other") }
                }
                .accessibilityIdentifier("going")
                Text(t("Only counts are shown. No names.")).font(.system(size: 12)).foregroundStyle(Theme.muted)
            }
        }
    }
}

/// Reviews with stars, an optional photo and "Booked" mark.
struct ReviewsSection: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm: ReviewsViewModel
    @State private var pick: PhotosPickerItem?

    init(targetId: String) { _vm = StateObject(wrappedValue: ReviewsViewModel(targetId: targetId)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(t("Reviews")).font(.system(size: 20, weight: .heavy))
                if !vm.list.isEmpty {
                    Image(systemName: "star.fill").foregroundStyle(Color(hex: 0xE8AE00))
                    Text(String(format: "%.1f", vm.average) + " (\(vm.list.count))").font(.system(size: 15, weight: .bold))
                }
                Spacer()
                if vm.mine(uid: session.uid) == nil {
                    Button(t("Write a review")) { vm.open = true }.font(.system(size: 14, weight: .bold)).accessibilityIdentifier("write-review")
                }
            }
            .padding(.top, 12)
            if vm.list.isEmpty { Text(t("No reviews yet.")).foregroundStyle(Theme.muted) }
            ForEach(vm.list) { r in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(r.ownerName).font(.system(size: 14, weight: .bold))
                        Text(String(repeating: "★", count: r.rating) + String(repeating: "☆", count: max(0, 5 - r.rating))).foregroundStyle(Color(hex: 0xE8AE00))
                        if r.booked { Pill(icon: "checkmark", text: t("Booked")) }
                        Spacer()
                        Text(Format.short(r.at)).font(.system(size: 12)).foregroundStyle(Theme.muted)
                    }
                    if !r.text.isEmpty { Text(r.text).font(.system(size: 14)) }
                    if let p = r.photo { PetPhoto(url: p).frame(width: 90, height: 90).clipShape(RoundedRectangle(cornerRadius: 10)) }
                    if r.ownerId == session.uid { Button(t("Delete"), role: .destructive) { Task { await vm.delete(r) } }.font(.system(size: 12)) }
                }
                .modifier(RowCard())
            }
        }
        .task { await vm.load() }
        .onChange(of: pick) { item in
            Task { if let data = try? await item?.loadTransferable(type: Data.self) { await vm.setPhoto(data) } }
        }
        .sheet(isPresented: $vm.open) {
            NavigationStack {
                Form {
                    HStack {
                        ForEach(1...5, id: \.self) { i in
                            Button { vm.rating = i } label: { Image(systemName: i <= vm.rating ? "star.fill" : "star").font(.system(size: 26)) }
                                .buttonStyle(.plain).foregroundStyle(Color(hex: 0xE8AE00))
                        }
                    }
                    TextField(t("What was it like?"), text: $vm.text, axis: .vertical).lineLimit(3...6)
                    PhotosPicker(selection: $pick, matching: .images) { Label(vm.photo == nil ? t("Add a photo") : t("Photo added"), systemImage: "photo") }
                    if let e = vm.error { FieldError(text: e) }
                }
                .navigationTitle(t("Write a review"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(t("Cancel")) { vm.open = false } }
                    ToolbarItem(placement: .confirmationAction) { Button(t("Send")) { Task { await vm.send() } }.disabled(vm.busy) }
                }
            }
        }
    }
}

struct ProviderView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm: ProviderViewModel
    @State private var booking = false

    init(id: String) { _vm = StateObject(wrappedValue: ProviderViewModel(id: id)) }

    var body: some View {
        ScrollView {
            if let p = vm.provider {
                VStack(alignment: .leading, spacing: 10) {
                    PetPhoto(url: p.photo).frame(height: 220).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 20))
                    Text(t("Sample provider")).font(.system(size: 12, weight: .bold)).padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Theme.soft).clipShape(Capsule())
                    Text(p.name).font(.system(size: 26, weight: .heavy))
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill").foregroundStyle(Color(hex: 0xE8AE00))
                        Text(String(format: "%.1f", p.rate)).bold()
                        Text("(\(p.rev)) · " + t(p.cat) + " · " + t(p.area)).foregroundStyle(Theme.muted)
                    }
                    Text(t(p.desc)).font(.system(size: 16))
                    (Text(t("{price} EGP", ["price": String(p.price)])).bold() + Text(" / " + t(p.unit))).font(.system(size: 18))
                    Button(t("Book")) { vm.reset(); booking = true }.buttonStyle(.pm(.honey)).accessibilityIdentifier("book")
                    ReviewsSection(targetId: p.id)
                }
                .padding(18)
            } else {
                EmptyStateView(icon: "questionmark", title: t("Not found"))
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $booking) { bookingSheet }
    }

    private var bookingSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if vm.done {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 48)).foregroundStyle(Theme.ok)
                        Text(t("Booked")).font(.system(size: 24, weight: .heavy))
                        Text(t("{day} at {time}", ["day": vm.dayLabel(vm.days[vm.dayIndex]), "time": vm.time])).font(.system(size: 16))
                        Text(vm.reminders > 0 ? t("We'll remind you before.") : t("Turn on notifications to get a reminder.")).foregroundStyle(Theme.muted)
                        Text(t("Demo booking. No payment taken.")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                        Button(t("Done")) { booking = false }.buttonStyle(.pm(.ink))
                    } else {
                        Text(t("Day")).font(.system(size: 15, weight: .bold))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(vm.days.indices, id: \.self) { i in
                                    Chip(title: vm.dayLabel(vm.days[i]), on: vm.dayIndex == i) { vm.dayIndex = i }
                                }
                            }
                        }
                        Text(t("Time")).font(.system(size: 15, weight: .bold))
                        FlowLayout { ForEach(ProviderViewModel.times, id: \.self) { s in Chip(title: s, on: vm.time == s) { vm.time = s } } }
                        if session.pets.count > 1 {
                            Text(t("Pet")).font(.system(size: 15, weight: .bold))
                            FlowLayout {
                                ForEach(session.pets) { p in Chip(title: p.name, on: (vm.petId ?? session.activePet?.id) == p.id) { vm.petId = p.id } }
                            }
                        }
                        PMField(placeholder: t("Location"), text: $vm.location)
                        if let e = vm.error { FieldError(text: e) }
                        BusyButton(title: t("Confirm booking"), kind: .honey, busy: vm.busy, disabled: session.activePet == nil) {
                            let pet = session.pets.first { $0.id == vm.petId } ?? session.activePet
                            Task { await vm.confirm(uid: session.uid, pet: pet) }
                        }
                        .accessibilityIdentifier("confirm-booking")
                        Text(t("Demo booking. No payment taken.")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                    }
                }
                .padding(18)
            }
            .navigationTitle(vm.provider?.name ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(t("Close")) { booking = false } } }
        }
    }
}

struct BusinessView: View {
    let id: String
    @StateObject private var vm = BusinessViewModel()

    var body: some View {
        ScrollView {
            switch vm.state {
            case .loading: ProgressView().padding(.top, 60)
            case .missing: EmptyStateView(icon: "storefront", title: t("Not found"))
            case .shown(let b):
                VStack(alignment: .leading, spacing: 10) {
                    IconTile(symbol: b.type == "Vet clinic" ? "cross.case" : "storefront")
                    HStack {
                        Text(b.name).font(.system(size: 26, weight: .heavy))
                        if b.verified { Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.ok) }
                    }
                    Text(t(b.type) + " · " + b.area).foregroundStyle(Theme.muted)
                    if !b.address.isEmpty { Text(b.address) }
                    if let h = b.hours, !h.isEmpty { Text(h).font(.system(size: 15, weight: .semibold)) }
                    if let p = b.priceFrom { Text(t("from {price} EGP", ["price": String(p)])).font(.system(size: 16, weight: .heavy)) }
                    if !b.about.isEmpty { Text(b.about).font(.system(size: 16)) }
                    HStack(spacing: 8) {
                        Button { Links.call(b.phone) } label: { Label(t("Call"), systemImage: "phone") }.buttonStyle(.pm(.ink))
                        Button { Links.whatsApp(b.phone) } label: { Label(t("WhatsApp"), systemImage: "message") }.buttonStyle(.pm(.outline))
                    }
                    Button { Links.maps(query: b.name + " " + b.address + " " + b.area) } label: { Label(t("Directions"), systemImage: "map") }.buttonStyle(.pm(.outline))
                    if let link = b.link, !link.isEmpty { Button(t("Website or page")) { Links.open(link) }.buttonStyle(.pm(.ghost)) }
                    ReviewsSection(targetId: b.id)
                }
                .padding(18)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await vm.load(id: id) }
    }
}

@MainActor
final class BookingsViewModel: ObservableObject {
    @Published private(set) var list: [Booking] = []
    @Published private(set) var loaded = false
    private let env: ExploreEnvironment
    init(env: ExploreEnvironment = .shared) { self.env = env }

    var upcoming: [Booking] { list.filter { !$0.cancelled && $0.start >= Format.nowMs() - 3_600_000 }.sorted { $0.start < $1.start } }
    var past: [Booking] { list.filter { $0.cancelled || $0.start < Format.nowMs() - 3_600_000 }.sorted { $0.start > $1.start } }

    func load(uid: String) async { list = (try? await env.bookings.mine(uid: uid)) ?? list; loaded = true }
    func cancel(_ b: Booking, uid: String) async {
        try? await env.bookings.cancel(id: b.id)
        Reminders.cancel(bookingId: b.id)
        await load(uid: uid)
    }
}

struct BookingsView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = BookingsViewModel()
    @State private var confirm: Booking?

    var body: some View {
        List {
            if vm.loaded && vm.list.isEmpty {
                EmptyStateView(icon: "calendar", title: t("No bookings yet"), text: t("Book a groomer, walker or trainer from Explore."))
            }
            if !vm.upcoming.isEmpty {
                Section(t("Upcoming")) { ForEach(vm.upcoming) { b in row(b, upcoming: true) } }
            }
            if !vm.past.isEmpty {
                Section(t("Past")) { ForEach(vm.past) { b in row(b, upcoming: false) } }
            }
        }
        .navigationTitle(t("My bookings"))
        .task { await vm.load(uid: session.uid) }
        .confirmationDialog(t("Cancel this booking?"), isPresented: Binding(get: { confirm != nil }, set: { if !$0 { confirm = nil } }), titleVisibility: .visible) {
            Button(t("Cancel booking"), role: .destructive) { if let b = confirm { Task { await vm.cancel(b, uid: session.uid) } } }
        }
    }

    private func row(_ b: Booking, upcoming: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(b.providerName).font(.system(size: 16, weight: .bold))
                Text(t("{day} at {time}", ["day": b.day, "time": b.time]) + " · " + b.petName).font(.system(size: 14))
                Text(t(b.category) + " · " + t("{price} EGP", ["price": String(b.price)])).font(.system(size: 13)).foregroundStyle(Theme.muted)
                if b.cancelled { Text(t("Cancelled")).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.no) }
            }
            Spacer()
            if upcoming { Button(t("Cancel")) { confirm = b }.foregroundStyle(Theme.no) }
        }
    }
}
