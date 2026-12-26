import SwiftUI

/// Service providers list their business. Egypt only. 2 months free, then Basic / Pro (DEMO payment).
@MainActor
final class MyBusinessViewModel: ObservableObject {
    static let steps: [(String, String)] = [
        ("Fill in your details", "Name, type, area, phone and a short description. About 2 minutes."),
        ("Pin your location", "Add your address and tap \"Use my current location\" while you are at the shop or clinic."),
        ("Get verified", "Vets send their Veterinary Syndicate card; others their commercial register. We check within 2 working days."),
        ("Answer customers fast", "Owners call or WhatsApp you from your listing. Fast replies get more customers."),
        ("2 months free, then a plan", "Your listing is free for 2 months. After that choose Basic or Pro to stay listed."),
        ("Follow the rules", "No selling or breeding animals and honest prices. Breaking the rules hides your listing."),
    ]
    static let plans: [(id: String, label: String, price: Int, perks: [String])] = [
        ("basic", "Basic", 299, ["Listed in Explore", "Call, WhatsApp and directions buttons"]),
        ("pro", "Pro", 599, ["Everything in Basic", "Shown first in your area", "Verified badge after checking papers"]),
    ]

    @Published private(set) var business: Business?
    @Published private(set) var loading = true
    @Published var editing = false
    @Published var form = BusinessInput(type: "")
    @Published var price = ""
    @Published var link = ""
    @Published var hours = ""
    @Published private(set) var errors: [String: String] = [:]
    @Published private(set) var busy = false
    @Published private(set) var locating = false
    @Published var plan = "basic"
    @Published var alert: String?
    @Published var askRemove = false
    private let repo: BusinessRepository

    init(repo: BusinessRepository = ExploreEnvironment.shared.businesses) { self.repo = repo }

    static func normPhone(_ p: String) -> String {
        var s = p.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "")
        if let r = s.range(of: "^(\\+|00)?20(?=1)", options: .regularExpression) { s.replaceSubrange(r, with: "0") }
        return s
    }

    static func check(_ f: BusinessInput, price: String, link: String) -> [String: String] {
        var e: [String: String] = [:]
        let trim = { (s: String) in s.trimmingCharacters(in: .whitespaces) }
        if trim(f.name).count < 2 { e["name"] = "Enter the business name" }
        if f.type.isEmpty { e["type"] = "Choose a type" }
        if trim(f.area).count < 2 { e["area"] = "Enter the area" }
        if trim(f.address).count < 5 { e["address"] = "Enter street, building or landmark" }
        if normPhone(f.phone).range(of: "^01[0125][0-9]{8}$", options: .regularExpression) == nil { e["phone"] = "Enter an 11-digit Egyptian mobile number" }
        if !trim(link).isEmpty && trim(link).range(of: "^https://\\S+$", options: [.regularExpression, .caseInsensitive]) == nil { e["link"] = "Start the link with https://" }
        if !trim(price).isEmpty && trim(price).range(of: "^[0-9]{1,6}$", options: .regularExpression) == nil { e["price"] = "Numbers only" }
        return e
    }

    func load(uid: String) async {
        do { business = try await repo.mine(uid: uid); if business == nil { editing = true } }
        catch { alert = t("Could not load") }
        loading = false
    }

    func startEdit() {
        if let b = business {
            form = BusinessInput(name: b.name, type: b.type, area: b.area, address: b.address, phone: b.phone, about: b.about, lat: b.lat, lng: b.lng)
            price = b.priceFrom.map(String.init) ?? ""; link = b.link ?? ""; hours = b.hours ?? ""
        }
        editing = true
    }

    func locate() async {
        locating = true
        defer { locating = false }
        guard let c = await LocationService.shared.current() else { alert = t("Allow location for PawMatch, or just type your address."); return }
        guard LocationService.inEgypt(c) else { alert = t("Business listings are only in Egypt for now."); return }
        form.lat = (c.latitude * 1e5).rounded() / 1e5; form.lng = (c.longitude * 1e5).rounded() / 1e5
    }

    @discardableResult
    func save(uid: String) async -> Bool {
        errors = Self.check(form, price: price, link: link)
        guard errors.isEmpty else { return false }
        busy = true
        defer { busy = false }
        var input = form
        input.name = input.name.trimmingCharacters(in: .whitespaces)
        input.area = input.area.trimmingCharacters(in: .whitespaces)
        input.address = input.address.trimmingCharacters(in: .whitespaces)
        input.phone = Self.normPhone(input.phone)
        input.about = input.about.trimmingCharacters(in: .whitespacesAndNewlines)
        let l = link.trimmingCharacters(in: .whitespaces), h = hours.trimmingCharacters(in: .whitespaces), p = price.trimmingCharacters(in: .whitespaces)
        input.link = l.isEmpty ? nil : l; input.hours = h.isEmpty ? nil : h; input.priceFrom = p.isEmpty ? nil : Int(p)
        do { try await repo.save(uid: uid, input, id: business?.id); editing = false; await load(uid: uid); return true }
        catch { alert = t("Not saved"); return false }
    }

    func buy(uid: String) async {
        busy = true
        defer { busy = false }
        do {
            let r = try await repo.demoPurchase(plan: plan, method: "Card (demo)")
            alert = t("Plan active") + "\n" + t(r.title) + " · " + egp(r.total) + "\n" + t("Demo payment: no money was charged.")
            await load(uid: uid)
        } catch { alert = t("Payment not completed") }
    }

    func remove() async {
        guard let b = business else { return }
        do { try await repo.delete(id: b.id); business = nil; form = BusinessInput(type: ""); editing = true }
        catch { alert = t("Not removed") }
    }
}

struct MyBusinessView: View {
    /// 1.6.2: step 2 of the service provider sign-up
    var signup = false
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm = MyBusinessViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                if vm.loading { ProgressView().frame(maxWidth: .infinity).padding(.top, 40) }
                if let b = vm.business, !vm.editing { card(b); plans }
                if vm.editing { editForm }
                Text(t("GUIDE FOR BUSINESSES")).font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.muted).padding(.top, 28)
                ForEach(Array(MyBusinessViewModel.steps.enumerated()), id: \.offset) { i, s in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(i + 1)").font(.system(size: 15, weight: .heavy)).frame(width: 30, height: 30).background(Theme.honey).clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t(s.0)).font(.system(size: 16, weight: .bold))
                            Text(t(s.1)).font(.system(size: 14)).foregroundStyle(Theme.muted)
                        }
                    }
                    .padding(.bottom, 8)
                }
                Text(t("Questions? Contact PawMatch support (email coming soon).")).font(.system(size: 13)).foregroundStyle(Theme.muted).underline()
            }
            .padding(18)
        }
        .navigationTitle(signup && vm.business == nil ? t("Tell us about your business") : t("My business"))
        .toolbar {
            if signup && vm.business == nil {
                ToolbarItem(placement: .primaryAction) {
                    Text(t("Step {n} of {total}", ["n": "2", "total": "2"])).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await vm.load(uid: session.uid) }
        .alert(vm.alert ?? "", isPresented: Binding(get: { vm.alert != nil }, set: { if !$0 { vm.alert = nil } })) { Button(t("OK")) {} }
        .confirmationDialog(t("Remove your listing?"), isPresented: $vm.askRemove, titleVisibility: .visible) {
            Button(t("Remove"), role: .destructive) { Task { await vm.remove() } }
        } message: { Text(t("Owners will no longer see it. You can list again later.")) }
    }

    static func planLine(_ b: Business) -> String {
        if !b.reviewed { return t("We review your business within 2 working days, then it shows in Explore.") }
        if let paid = b.paidUntil, paid > Format.nowMs() {
            return t("{plan} plan until {date}", ["plan": b.plan == "pro" ? "Pro" : "Basic", "date": Format.date(paid)])
        }
        return t("Free until {date}", ["date": Format.date(b.freeUntil)])
    }

    private func card(_ b: Business) -> some View {
        let live = b.isLive
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading) {
                    Text(b.name).font(.system(size: 22, weight: .heavy))
                    Text(t(b.type) + " · " + b.area).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(!b.reviewed ? t("Under review") : live ? t("Live") : t("Hidden")).font(.system(size: 12, weight: .heavy)).foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 3).background(!b.reviewed ? Theme.ink : live ? Theme.ok : Theme.no).clipShape(Capsule())
            }
            Text(Self.planLine(b)).font(.system(size: 16)).padding(.top, 6)
            Text(b.verified ? t("Verified by PawMatch ✓") : t("Not verified yet: send your papers to get the badge")).foregroundStyle(Theme.muted)
            Text(b.lat != nil ? t("Location pinned ✓") : t("No map pin yet: add it so owners get exact directions")).foregroundStyle(Theme.muted)
            HStack(spacing: 8) {
                Button { vm.startEdit() } label: { Label(t("Edit details"), systemImage: "square.and.pencil") }.buttonStyle(.pm(.outline))
                NavigationLink { BusinessView(id: b.id) } label: {
                    Label(t("See listing"), systemImage: "eye").font(.system(size: 16, weight: .bold)).frame(maxWidth: .infinity).frame(height: 52)
                        .overlay(Capsule().stroke(Theme.line, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 10)
        }
        .padding(16).background(Theme.honeySoft).overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.honey, lineWidth: 1.5))
        .clipShape(RoundedRectangle(cornerRadius: 20)).accessibilityIdentifier("business-card")
    }

    private var plans: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("AFTER THE FREE 2 MONTHS")).font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.muted).padding(.top, 18)
            HStack(alignment: .top, spacing: 10) {
                ForEach(MyBusinessViewModel.plans, id: \.id) { p in
                    Button { vm.plan = p.id } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(t(p.label)).font(.system(size: 16, weight: .bold))
                            Text(t("{price} EGP", ["price": String(p.price)])).font(.system(size: 22, weight: .heavy))
                            Text(t("per month")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                            ForEach(p.perks, id: \.self) { x in Text("• " + t(x)).font(.system(size: 13)) }
                        }
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(vm.plan == p.id ? Theme.honeySoft : .clear)
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(vm.plan == p.id ? Theme.ink : Theme.line, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
            BusyButton(title: t("Pay EGP {price} (demo)", ["price": vm.plan == "pro" ? "599" : "299"]), kind: .honey, busy: vm.busy) {
                Task { await vm.buy(uid: session.uid) }
            }
            Text(t("Early Access demo payment: nothing is charged. Time is added after your free period.")).font(.system(size: 12)).foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity)
            Button(t("Remove my listing")) { vm.askRemove = true }.buttonStyle(.pm(.ghost))
        }
    }

    private var editForm: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(vm.business == nil ? t("List your business") : t("Edit your business")).font(.system(size: 22, weight: .heavy))
            Text(t("Free for 2 months. Egypt only. Fields with") + " * " + t("are required.")).font(.system(size: 14)).foregroundStyle(Theme.muted)
            label("Business name", true); PMField(placeholder: t("Happy Paws Pet Shop"), text: $vm.form.name).accessibilityIdentifier("biz-name"); err("name")
            label("Type", true)
            FlowLayout { ForEach(Business.types, id: \.self) { ty in Chip(title: t(ty), on: vm.form.type == ty) { vm.form.type = ty } } }
            err("type")
            label("Area", true); PMField(placeholder: t("Fifth Settlement, New Cairo"), text: $vm.form.area).accessibilityIdentifier("biz-area"); err("area")
            label("Address", true); PMField(placeholder: t("Street, building, landmark"), text: $vm.form.address).accessibilityIdentifier("biz-address"); err("address")
            Button { Task { await vm.locate() } } label: {
                HStack {
                    if vm.locating { ProgressView() } else { Image(systemName: vm.form.lat != nil ? "checkmark.circle.fill" : "location") }
                    Text(vm.form.lat != nil
                         ? t("Location pinned ({lat}, {lng})", ["lat": String(vm.form.lat ?? 0), "lng": String(vm.form.lng ?? 0)])
                         : t("Use my current location")).font(.system(size: 15, weight: .bold))
                    Spacer()
                }
                .padding(12).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain).padding(.top, 6).accessibilityIdentifier("biz-locate")
            label("Phone or WhatsApp", true); PMField(placeholder: "010 1234 5678", text: $vm.form.phone, keyboard: .phonePad).accessibilityIdentifier("biz-phone"); err("phone")
            label("Opening hours"); PMField(placeholder: t("Sat–Thu 10am–10pm"), text: $vm.hours)
            label("Prices from (EGP)"); PMField(placeholder: "250", text: $vm.price, keyboard: .numberPad); err("price")
            label("Facebook, Instagram or website"); PMField(placeholder: t("https://facebook.com/yourpage"), text: $vm.link, keyboard: .URL); err("link")
            label("About your business")
            TextField(t("What you offer, who you are"), text: $vm.form.about, axis: .vertical).lineLimit(3...6)
                .padding(14).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 14))
            BusyButton(title: vm.business == nil ? t("Send for review") : t("Save changes"), busy: vm.busy) {
                let isNew = vm.business == nil
                Task { if await vm.save(uid: session.uid), isNew, signup { dismiss() } }
            }
            .padding(.top, 18).accessibilityIdentifier("biz-save")
            if vm.business == nil {
                Text(t("We review the business before it shows in Explore.")).font(.system(size: 12)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
            }
            if vm.business != nil { Button(t("Cancel")) { vm.editing = false }.buttonStyle(.pm(.ghost)) }
        }
    }

    private func label(_ s: String, _ required: Bool = false) -> some View {
        (Text(t(s)) + (required ? Text(" *").foregroundColor(Theme.no) : Text(""))).font(.system(size: 14, weight: .bold)).padding(.top, 12)
    }
    @ViewBuilder private func err(_ k: String) -> some View { if let e = vm.errors[k] { FieldError(text: e) } }
}
