import PhotosUI
import SwiftUI

/// Explore: Services, Places, Guides, Community (same as the other app).
struct ExploreView: View {
    enum Segment: String, CaseIterable { case services = "Services", places = "Places", guides = "Guides", community = "Community" }
    @State private var segment: Segment = .services
    @StateObject private var origin = OriginStore()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(Segment.allCases, id: \.self) { s in
                        Button { segment = s } label: {
                            Text(t(s.rawValue)).font(.system(size: 14, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(segment == s ? Color.white : .clear).clipShape(Capsule())
                                .shadow(color: .black.opacity(segment == s ? 0.08 : 0), radius: 3, y: 1)
                        }
                        .buttonStyle(.plain).accessibilityIdentifier("seg-\(s.rawValue)")
                    }
                }
                .padding(4).background(Theme.soft).clipShape(Capsule()).padding(.horizontal, 18).padding(.bottom, 10)

                switch segment {
                case .services: ServicesView(origin: origin) { segment = .places }
                case .places: PlacesListView(origin: origin)
                case .guides: GuidesListView()
                case .community: CommunityView()
                }
            }
            .navigationTitle(t("Explore"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(origin.message ?? "", isPresented: Binding(get: { origin.message != nil }, set: { if !$0 { origin.message = nil } })) {
                Button(t("OK")) { origin.message = nil }
            }
        }
    }
}

/// "Near you" bar with "Use my location".
struct NearYouBar: View {
    let title: String
    var soft = true
    @ObservedObject var origin: OriginStore
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        HStack(spacing: 10) {
            if soft { Image(systemName: "location").foregroundStyle(Color(hex: 0xE8AE00)) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .bold))
                Text(origin.subtitle(pet: session.activePet)).font(.system(size: 13)).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer()
            Button { Task { await origin.locate() } } label: {
                Label(origin.locating ? t("Finding…") : t("Use my location"), systemImage: "location")
                    .font(.system(size: 13, weight: .bold)).padding(.horizontal, 12).frame(height: 36)
                    .background(Color.white).overlay(Capsule().stroke(Theme.line)).clipShape(Capsule())
            }
            .buttonStyle(.plain).accessibilityIdentifier("use-location")
        }
        .padding(soft ? 12 : 0)
        .background(soft ? Theme.honeySoft : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.bottom, 10)
    }
}

// MARK: - Services

struct ServicesView: View {
    @ObservedObject var origin: OriginStore
    let goPlaces: () -> Void
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = ServicesViewModel()
    @ObservedObject private var saved = SavedPlaces.shared

    var body: some View {
        let o = origin.origin(pet: session.activePet)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button { vm.category = vm.emergency ? "All" : "Emergency" } label: {
                            HStack(spacing: 7) {
                                Circle().fill(vm.emergency ? Color.white : Theme.no).frame(width: 9, height: 9)
                                Text(t("Emergency 24/7")).font(.system(size: 14, weight: .bold))
                            }
                            .foregroundStyle(vm.emergency ? Color.white : Theme.no)
                            .padding(.horizontal, 14).frame(height: 40)
                            .background(vm.emergency ? Theme.no : .clear)
                            .overlay(Capsule().stroke(Theme.no, lineWidth: 1.5)).clipShape(Capsule())
                        }
                        .buttonStyle(.plain).accessibilityIdentifier("chip-emergency")
                        Rectangle().fill(Theme.line).frame(width: 1, height: 26)
                        ForEach(ServicesViewModel.categories, id: \.self) { c in Chip(title: t(c), on: vm.category == c) { vm.category = c } }
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.horizontal, -18)

                NearYouBar(title: vm.emergency ? t("24-hour vets near you") : t("Near you"), origin: origin)

                if let next = vm.nextBooking, !vm.emergency {
                    NavigationLink { BookingsView() } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "calendar").font(.system(size: 20))
                            VStack(alignment: .leading) {
                                Text(next.providerName).font(.system(size: 16, weight: .bold))
                                Text(t("{day} at {time}", ["day": next.day, "time": next.time]) + " · " + next.petName).font(.system(size: 14))
                            }
                            Spacer()
                            Image(systemName: "chevron.forward").foregroundStyle(Theme.muted)
                        }
                        .padding(14).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("next-booking")
                }

                if vm.emergency {
                    let near = vm.clinics(origin: o).filter { ($0.1 ?? 1e9) <= 15 }
                    Text(o != nil && near.isEmpty ? t("No 24-hour vet within 15 km of this area. Nearest ones below.") : t("Call on the way so the clinic is ready. Hours can change."))
                        .font(.system(size: 15)).padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: 0xFDECEA)).clipShape(RoundedRectangle(cornerRadius: 14))
                }

                if !vm.samples.isEmpty {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading) {
                            Text(t("Recommended near you")).font(.system(size: 22, weight: .heavy))
                            Text(t("Sample providers")).font(.system(size: 13)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        if vm.samples.count > 1 {
                            Button(vm.showAllSamples ? t("Show less") : t("See all")) { vm.showAllSamples.toggle() }
                                .font(.system(size: 15, weight: .bold)).foregroundStyle(Color(hex: 0xE8AE00))
                        }
                    }
                    .padding(.top, 14)
                    if vm.showAllSamples {
                        ForEach(vm.samples) { p in NavigationLink { ProviderView(id: p.id) } label: { SampleCard(p: p, wide: true) }.buttonStyle(.plain) }
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(vm.samples) { p in
                                    NavigationLink { ProviderView(id: p.id) } label: { SampleCard(p: p) }.buttonStyle(.plain)
                                        .accessibilityIdentifier("sample-\(p.id)")
                                }
                            }
                            .padding(.horizontal, 18)
                        }
                        .padding(.horizontal, -18)
                    }
                }

                let real = vm.realListings(origin: o)
                if vm.showClinics || !real.isEmpty {
                    Text(vm.emergency ? t("24-hour vets") : t("Clinics & animal hospitals")).font(.system(size: 22, weight: .heavy)).padding(.top, 14)
                }
                ForEach(real, id: \.0.id) { b, km in
                    NavigationLink { BusinessView(id: b.id) } label: {
                        HStack(spacing: 12) {
                            IconTile(symbol: b.type == "Vet clinic" ? "cross.case" : "storefront")
                            VStack(alignment: .leading, spacing: 2) {
                                Text(b.name + (b.verified ? "  ✓" : "")).font(.system(size: 15, weight: .bold)).lineLimit(1)
                                Text([t(b.type), b.area, Format.kmText(km)].filter { !$0.isEmpty }.joined(separator: " · ")).font(.system(size: 13)).foregroundStyle(Theme.muted).lineLimit(1)
                            }
                            Spacer()
                            if let price = b.priceFrom {
                                Text(t("from {price} EGP", ["price": String(price)])).font(.system(size: 13, weight: .heavy)).foregroundStyle(Color(hex: 0xE8AE00))
                                    .padding(.horizontal, 10).padding(.vertical, 5).background(Theme.honeySoft).clipShape(Capsule())
                            }
                        }
                        .modifier(RowCard())
                    }
                    .buttonStyle(.plain)
                }
                if vm.showClinics {
                    ForEach(vm.clinics(origin: o), id: \.0.id) { d, km in ClinicRow(d: d, km: km) }
                    Text(t("From public sources, checked {date}. Call before you go.", ["date": vm.content.checked])).font(.system(size: 12)).foregroundStyle(Theme.muted)
                }

                if !vm.emergency && vm.category == "All" {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading) {
                            Text(t("Pet-friendly places")).font(.system(size: 22, weight: .heavy))
                            Text(t("Places nearby")).font(.system(size: 13)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Button(t("See all"), action: goPlaces).font(.system(size: 15, weight: .bold)).foregroundStyle(Color(hex: 0xE8AE00))
                    }
                    .padding(.top, 14)
                    ForEach(vm.nearPlaces(origin: o), id: \.0.id) { d, km in PlaceCard(d: d, km: km, saved: saved.has(d.id), rating: nil) { saved.toggle(d.id) } }
                }
            }
            .padding(.horizontal, 18).padding(.bottom, 30)
        }
        .task { await vm.load(uid: session.uid) }
    }
}

struct RowCard: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(12).background(Color.white).overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line)).clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct IconTile: View {
    let symbol: String
    var urgent = false
    var body: some View {
        Image(systemName: symbol).font(.system(size: 20)).foregroundStyle(urgent ? Theme.no : Color(hex: 0xE8AE00))
            .frame(width: 46, height: 46).background(urgent ? Color(hex: 0xFDECEA) : Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

/// Compact clinic row: icon tile, name, area · km · Open 24/7, and "Call now".
struct ClinicRow: View {
    let d: Directory
    let km: Double?
    var body: some View {
        NavigationLink { PlaceDetailView(id: d.id) } label: {
            HStack(spacing: 12) {
                IconTile(symbol: d.icon, urgent: d.is24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(d.name).font(.system(size: 15, weight: .bold)).lineLimit(2)
                    Text([t(d.area), Format.kmText(km), d.is24 ? t("Open 24/7") : t(d.hours)].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.system(size: 13)).foregroundStyle(Theme.muted).lineLimit(1)
                }
                Spacer()
                if d.phone != nil {
                    Button { Links.call(d.phone) } label: {
                        Label(t("Call now"), systemImage: "phone").font(.system(size: 13, weight: .bold)).padding(.horizontal, 11).frame(height: 34)
                            .overlay(Capsule().stroke(Theme.line))
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("call-\(d.id)")
                }
            }
            .modifier(RowCard())
        }
        .buttonStyle(.plain).accessibilityIdentifier("dir-\(d.id)")
    }
}

/// Drawn picture for a place without a photo.
struct PlaceArt: View {
    let kind: Directory.Kind
    var body: some View {
        let colors: [Directory.Kind: (UInt32, UInt32)] = [.park: (0xCDEFD3, 0x4FA84A), .cafe: (0xFBD9CC, 0xB8664A), .beach: (0xCDEBF6, 0x5BB6E0), .clinic: (0xFFE8A3, 0xC98A34)]
        let c = colors[kind] ?? (0xFFE8A3, 0xC98A34)
        ZStack {
            Color(hex: c.0)
            Image(systemName: Directory.symbol(kind)).font(.system(size: 30)).foregroundStyle(Color(hex: c.1))
        }
    }
}

extension Directory {
    static func symbol(_ k: Kind) -> String {
        switch k { case .park: return "leaf.fill"; case .cafe: return "cup.and.saucer.fill"; case .beach: return "water.waves"; case .clinic: return "cross.case.fill" }
    }
}

/// Place card: picture, tag, name, area · km, hours, call and save. Stars only from real PawMatch reviews.
struct PlaceCard: View {
    let d: Directory
    let km: Double?
    let saved: Bool
    let rating: (Double, Int)?
    let onSave: () -> Void

    var body: some View {
        NavigationLink { PlaceDetailView(id: d.id) } label: {
            HStack(alignment: .top, spacing: 12) {
                Group { if let p = d.photo { PetPhoto(url: p) } else { PlaceArt(kind: d.kind) } }
                    .frame(width: 92, height: 100).clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Label(t(d.tag), systemImage: Directory.symbol(d.kind)).font(.system(size: 12, weight: .semibold))
                            .padding(.horizontal, 7).padding(.vertical, 3).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 8))
                        Spacer()
                        if let r = rating {
                            HStack(spacing: 2) {
                                Image(systemName: "star.fill").font(.system(size: 11)).foregroundStyle(Color(hex: 0xE8AE00))
                                Text(String(format: "%.1f", r.0)).font(.system(size: 12, weight: .heavy))
                                Text("(\(r.1))").font(.system(size: 11)).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                    Text(d.name).font(.system(size: 16, weight: .bold)).lineLimit(1)
                    Text([t(d.area), Format.kmText(km)].filter { !$0.isEmpty }.joined(separator: " · ")).font(.system(size: 13)).foregroundStyle(Theme.muted).lineLimit(1)
                    HStack {
                        (d.is24 ? Text(t("Open now") + " · ").foregroundColor(Theme.ok).bold() : Text(""))
                            + Text(t(d.hours)).foregroundColor(Theme.muted)
                        Spacer()
                        if d.phone != nil { Button { Links.call(d.phone) } label: { Image(systemName: "phone") }.buttonStyle(.plain) }
                        Button(action: onSave) { Image(systemName: saved ? "bookmark.fill" : "bookmark").foregroundStyle(saved ? Color(hex: 0xE8AE00) : Theme.ink) }
                            .buttonStyle(.plain).accessibilityIdentifier("save-\(d.id)")
                    }
                    .font(.system(size: 13))
                }
            }
            .padding(10).background(Color.white).overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line)).clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain).accessibilityIdentifier("place-\(d.id)")
    }
}

struct SampleCard: View {
    let p: Provider
    var wide = false
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            PetPhoto(url: p.photo).aspectRatio(16 / 10, contentMode: .fill).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(alignment: .topLeading) {
                    Text(t(p.cat)).font(.system(size: 12, weight: .bold)).padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Color.white).clipShape(RoundedRectangle(cornerRadius: 8)).padding(8)
                }
            Text(p.name).font(.system(size: 15, weight: .bold)).lineLimit(1).padding(.top, 4)
            HStack(spacing: 3) {
                Image(systemName: "star.fill").font(.system(size: 12)).foregroundStyle(Color(hex: 0xE8AE00))
                Text(String(format: "%.1f", p.rate)).font(.system(size: 14, weight: .heavy))
                Text("(\(p.rev))").font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            HStack {
                Text(t(p.area)).font(.system(size: 13)).foregroundStyle(Theme.muted)
                Spacer()
                (Text(t("{price} EGP", ["price": String(p.price)])).bold() + Text(" / " + t(p.unit))).font(.system(size: 13))
            }
        }
        .padding(10).frame(width: wide ? nil : 200).frame(maxWidth: wide ? .infinity : nil)
        .background(Color.white).overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line)).clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Places

struct PlacesListView: View {
    @ObservedObject var origin: OriginStore
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = PlacesViewModel()
    @ObservedObject private var saved = SavedPlaces.shared

    var body: some View {
        let o = origin.origin(pet: session.activePet)
        let list = vm.list(saved: saved, origin: o)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(t("Parks, cafés and beaches where pets are welcome.")).font(.system(size: 14)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        let labels: [PlacesViewModel.Filter: String] = [.all: "All", .park: "Parks", .cafe: "Cafés", .beach: "Beaches", .saved: "Saved"]
                        ForEach(PlacesViewModel.Filter.allCases, id: \.self) { f in Chip(title: t(labels[f] ?? ""), on: vm.filter == f) { vm.filter = f } }
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.horizontal, -18)
                NearYouBar(title: t("Nearest first"), soft: false, origin: origin)
                Button {
                    let lat = o?.0 ?? 30.03, lng = o?.1 ?? 31.47
                    Links.open("https://www.google.com/maps/search/pet+friendly/@\(lat),\(lng),12z")
                } label: {
                    HStack {
                        Image(systemName: "map")
                        Text(t("View on map")).font(.system(size: 15, weight: .bold))
                        Spacer()
                        Image(systemName: "pawprint.fill").foregroundStyle(Color(hex: 0xE8AE00))
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                    }
                    .padding(14).background(Theme.soft).overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line)).clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                if list.isEmpty {
                    Text(t("Tap the bookmark on a place to save it here.")).foregroundStyle(Theme.muted).frame(maxWidth: .infinity).padding(.top, 24)
                }
                ForEach(list, id: \.0.id) { d, km in PlaceCard(d: d, km: km, saved: saved.has(d.id), rating: vm.ratings[d.id]) { saved.toggle(d.id) } }
                if vm.filter == .beach || vm.filter == .all {
                    ForEach(vm.content.beachRules, id: \.self) { r in Text("• " + t(r)).font(.system(size: 13)).foregroundStyle(Theme.muted) }
                }
                Text(t("From public sources, checked {date}. Call before you go.", ["date": vm.content.checked])).font(.system(size: 12)).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 18).padding(.bottom, 30)
        }
        .task { await vm.load() }
    }
}

// MARK: - Guides

struct GuidesListView: View {
    @EnvironmentObject private var lang: L10n
    private let content = ExploreContent.shared
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(t("Short care and safety guides for pet owners in Egypt.")).font(.system(size: 14)).foregroundStyle(Theme.muted)
                ForEach(content.guides) { g in
                    NavigationLink { GuideDetailView(guide: g) } label: {
                        HStack(spacing: 12) {
                            Image(systemName: g.symbol).font(.system(size: 22)).frame(width: 52, height: 52).background(Theme.honey).clipShape(RoundedRectangle(cornerRadius: 16))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(g.content(arabic: lang.isRTL).title).font(.system(size: 16, weight: .bold)).multilineTextAlignment(.leading)
                                Text(t(g.forWho) + " · " + t("{n} min read", ["n": String(g.minutes)])).font(.system(size: 14)).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.forward").foregroundStyle(Theme.muted)
                        }
                        .padding(12).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("guide-\(g.id)")
                }
                Text(t("General advice, not a diagnosis. A partner vet will review these guides before Early Access.")).font(.system(size: 12)).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 18).padding(.bottom, 30)
        }
    }
}

struct GuideDetailView: View {
    let guide: Guide
    @EnvironmentObject private var lang: L10n
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        let c = guide.content(arabic: lang.isRTL)
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: guide.symbol).font(.system(size: 30)).frame(width: 64, height: 64).background(Theme.honey).clipShape(RoundedRectangle(cornerRadius: 20))
                Text(c.title).font(.system(size: 28, weight: .heavy)).padding(.top, 8)
                Text(t(guide.forWho) + " · " + t("{n} min read", ["n": String(guide.minutes)])).foregroundStyle(Theme.muted)
                Text(c.intro).font(.system(size: 17)).padding(.top, 8)
                ForEach(c.sections, id: \.self) { s in
                    Text(s.heading).font(.system(size: 22, weight: .heavy)).padding(.top, 14)
                    ForEach(s.items, id: \.self) { item in
                        HStack(alignment: .top, spacing: 8) { Text("•"); Text(item).font(.system(size: 16)) }
                    }
                }
                if ["emergency", "poisons", "heat"].contains(guide.id) {
                    let pet = session.activePet
                    let near = ExploreContent.shared.clinics.filter(\.is24).map { ($0, Format.km((pet?.lat, pet?.lng), $0.lat, $0.lng)) }
                        .sorted { ($0.1 ?? 1e9) < ($1.1 ?? 1e9) }.prefix(3)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(t("24-hour vets near you")).font(.system(size: 16, weight: .bold))
                        ForEach(Array(near), id: \.0.id) { d, km in
                            HStack {
                                NavigationLink { PlaceDetailView(id: d.id) } label: { Text(d.name + (km.map { " · " + Format.kmText($0) } ?? "")).foregroundStyle(Theme.ink) }
                                Spacer()
                                Button { Links.call(d.phone) } label: { Image(systemName: "phone").frame(width: 40, height: 40).background(Color.white).clipShape(Circle()) }
                            }
                        }
                    }
                    .padding(14).background(Color(hex: 0xFDECEA)).clipShape(RoundedRectangle(cornerRadius: 18)).padding(.top, 18)
                }
                Text(t("General advice, not a diagnosis. A partner vet will review these guides before Early Access.")).font(.system(size: 12)).foregroundStyle(Theme.muted).padding(.top, 18)
            }
            .padding(18)
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}
