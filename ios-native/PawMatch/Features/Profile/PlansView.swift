import SwiftUI

/// Gold / Premium. DEMO PAYMENT: nothing is charged and no card details are asked for.
@MainActor
final class PlansViewModel: ObservableObject {
    static let features: [String: [(String, String)]] = [
        "gold": [("Start chats and plan playdates first", "bubble.left.and.bubble.right"), ("See everyone who liked your pet", "heart"),
                 ("Give a match 24 more hours", "clock"), ("Share 24-hour stories (coming soon)", "sparkles")],
        "premium": [("Everything in Gold", "checkmark.circle"), ("Create your own community events (coming soon)", "calendar"),
                    ("Up to 5 pets on one account", "pawprint")],
    ]
    static let methodIcon = ["Card (demo)": "creditcard", "Mobile wallet (demo)": "iphone", "Fawry (demo)": "storefront"]

    @Published var tier: String
    @Published var planId: String
    @Published var method = "Card (demo)"
    @Published private(set) var busy = false
    @Published private(set) var done: Payment?
    @Published var error: String?
    private let repo: PlansRepository

    init(tier: String = "gold", repo: PlansRepository = ExploreEnvironment.shared.plans) {
        self.tier = tier; planId = tier == "premium" ? "p1" : "m1"; self.repo = repo
    }

    var plan: Plan { Plan.all.first { $0.id == planId } ?? Plan.all[0] }
    var plans: [Plan] { Plan.all.filter { $0.tier == tier } }
    func pick(_ t: String) { tier = t; planId = t == "gold" ? "m1" : "p1" }

    func pay() async -> Bool {
        busy = true
        defer { busy = false }
        do { done = try await repo.demoPurchase(planId: planId, method: method); return true }
        catch { self.error = t("Please try again."); return false }
    }
}

func egp(_ n: Int) -> String { L10n.shared.isRTL ? "\(n) ج.م" : "EGP \(n.formatted())" }

struct PlansView: View {
    var why: String?
    @EnvironmentObject private var session: SessionStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm: PlansViewModel

    init(why: String? = nil, tier: String = "gold") {
        self.why = why
        _vm = StateObject(wrappedValue: PlansViewModel(tier: tier))
    }

    var body: some View {
        if let done = vm.done {
            VStack(alignment: .leading, spacing: 8) {
                Spacer()
                Image(systemName: "checkmark.circle.fill").font(.system(size: 64))
                Text(vm.tier == "gold" ? t("You're Gold!") : t("You're Premium!")).font(.system(size: 30, weight: .heavy)).padding(.top, 10)
                Text(t(done.title) + " · " + egp(done.total)).font(.system(size: 17))
                Text(t("Receipt {id}", ["id": done.id]) + " · " + t(done.method)).font(.system(size: 14))
                Text(t("Demo payment: no money was charged.")).font(.system(size: 14)).padding(.top, 8)
                Spacer()
                Button(t("Continue")) { dismiss() }.buttonStyle(.pm(.ink))
            }
            .padding(28).frame(maxWidth: .infinity, alignment: .leading).background(Theme.honey.ignoresSafeArea())
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label("PawMatch", systemImage: "pawprint.fill").font(.system(size: 18, weight: .heavy))
                            Spacer()
                            Button { dismiss() } label: { Image(systemName: "xmark").frame(width: 40, height: 40).background(Color.white.opacity(0.6)).clipShape(Circle()) }
                                .buttonStyle(.plain)
                        }
                        Text(why.map { t($0) } ?? t("Find the right friends faster")).font(.system(size: 28, weight: .heavy)).padding(.top, 10)
                        if let p = session.profile, p.isGold, let until = p.tierUntil {
                            Text(t("You have {plan} until {date}", ["plan": p.tier == "gold" ? t("Gold") : t("Premium"), "date": Format.date(until)]))
                        }
                    }
                    .padding(18).padding(.bottom, 6).background(Theme.honey)
                    .clipShape(UnevenRounded(radius: 28))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 0) {
                            ForEach(["gold", "premium"], id: \.self) { x in
                                Button { vm.pick(x) } label: {
                                    Text(x == "gold" ? t("Gold") : t("Premium")).font(.system(size: 15, weight: .heavy)).frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(vm.tier == x ? Color.white : .clear).clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(4).background(Theme.soft).clipShape(Capsule())

                        ForEach(PlansViewModel.features[vm.tier] ?? [], id: \.0) { f, icon in
                            HStack(spacing: 12) { Image(systemName: icon).frame(width: 24); Text(t(f)).font(.system(size: 16, weight: .semibold)) }.padding(.vertical, 4)
                        }

                        HStack(spacing: 10) {
                            ForEach(vm.plans) { p in
                                Button { vm.planId = p.id } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(t(p.label)).font(.system(size: 15, weight: .bold))
                                        Text(egp(p.price)).font(.system(size: 22, weight: .heavy))
                                        Text(p.save.map { t($0) } ?? " ").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.ok)
                                    }
                                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                                    .background(vm.planId == p.id ? Theme.honeySoft : .clear)
                                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(vm.planId == p.id ? Theme.ink : Theme.line, lineWidth: 1.5))
                                }
                                .buttonStyle(.plain).accessibilityIdentifier("plan-\(p.id)")
                            }
                        }
                        .padding(.top, 6)

                        Text(t("PAY WITH")).font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.muted).padding(.top, 10)
                        ForEach(Plan.methods, id: \.self) { m in
                            Button { vm.method = m } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: PlansViewModel.methodIcon[m] ?? "creditcard").frame(width: 24)
                                    Text(t(m.replacingOccurrences(of: " (demo)", with: ""))).font(.system(size: 16, weight: .bold))
                                    Spacer()
                                    Image(systemName: vm.method == m ? "largecircle.fill.circle" : "circle")
                                }
                                .padding(14).background(vm.method == m ? Theme.honeySoft : .clear)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(vm.method == m ? Theme.ink : Theme.line, lineWidth: 1.5))
                            }
                            .buttonStyle(.plain)
                        }
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "info.circle")
                            Text(t("Early Access demo payment: no money is charged and no card details are needed.")).font(.system(size: 14))
                        }
                        .padding(12).background(Theme.honeySoft).clipShape(RoundedRectangle(cornerRadius: 14))
                        if let e = vm.error { FieldError(text: e) }
                        BusyButton(title: t("Pay {price} (demo)", ["price": egp(vm.plan.price)]), kind: .honey, busy: vm.busy) {
                            Task { if await vm.pay() { await session.reload() } }
                        }
                        .padding(.top, 8).accessibilityIdentifier("pay")
                        Text(t("{n} days of {plan}. Not renewed automatically.", ["n": String(vm.plan.days), "plan": vm.tier == "gold" ? t("Gold") : t("Premium")]))
                            .font(.system(size: 12)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
                    }
                    .padding(18)
                }
            }
        }
    }
}

/// Rounded only at the bottom (iOS 16 friendly).
struct UnevenRounded: Shape {
    let radius: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - radius, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - radius), control: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Notifications

@MainActor
final class NotificationsViewModel: ObservableObject {
    struct Item: Identifiable { let id: String; let icon: String; let title: String; let at: Double; let fresh: Bool; let matchId: String? }
    @Published private(set) var items: [Item] = []
    @Published private(set) var loaded = false
    private let app: AppEnvironment
    private let explore: ExploreEnvironment
    init(app: AppEnvironment = .shared, explore: ExploreEnvironment = .shared) { self.app = app; self.explore = explore }

    func load(uid: String, myPetIds: Set<String>) async {
        let matches = (try? await app.chats.myMatches()) ?? []
        let bookings = (try? await explore.bookings.mine(uid: uid)) ?? []
        var pets: [String: Pet] = [:]
        for m in matches { if let id = m.otherPetId(myPetIds: myPetIds), pets[id] == nil, let p = try? await app.pets.pet(id: id) { pets[id] = p } }
        var list: [Item] = []
        for m in matches {
            let other = m.otherPetId(myPetIds: myPetIds).flatMap { pets[$0] }
            list.append(Item(id: "m" + m.id, icon: "heart.fill", title: t("New match with {name}", ["name": other?.name ?? t("a pet")]),
                             at: m.createdAt, fresh: m.lastSender == nil, matchId: m.id))
            if let last = m.lastSender, last != uid, (m.readAt[uid] ?? 0) < m.lastAt, let text = m.lastText {
                list.append(Item(id: "u" + m.id, icon: "bubble.left.fill", title: (other?.ownerName ?? t("Someone")) + ": " + text, at: m.lastAt, fresh: true, matchId: m.id))
            }
        }
        for b in bookings {
            list.append(Item(id: "b" + b.id, icon: "calendar", title: t("{cat} booked with {place}, {day} at {time}",
                                                                          ["cat": t(b.category), "place": b.providerName, "day": b.day, "time": b.time]),
                             at: b.at, fresh: false, matchId: nil))
        }
        items = list.sorted { $0.at > $1.at }
        loaded = true
    }
}

struct NotificationsView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = NotificationsViewModel()

    var body: some View {
        List {
            if vm.loaded && vm.items.isEmpty {
                Text(t("Matches, messages and appointments show up here.")).foregroundStyle(Theme.muted).frame(maxWidth: .infinity).padding(.top, 30)
            }
            ForEach(vm.items) { n in
                let row = HStack(spacing: 12) {
                    Image(systemName: n.icon).frame(width: 44, height: 44).background(n.fresh ? Theme.honeySoft : Theme.soft).clipShape(Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(n.title).font(.system(size: 15, weight: n.fresh ? .heavy : .semibold)).lineLimit(2)
                        Text(Format.short(n.at)).font(.system(size: 13)).foregroundStyle(Theme.muted)
                    }
                }
                if let id = n.matchId { NavigationLink { ChatView(matchId: id) } label: { row } } else { row }
            }
        }
        .listStyle(.plain)
        .navigationTitle(t("Notifications"))
        .task { await vm.load(uid: session.uid, myPetIds: Set(session.pets.map(\.id))) }
    }
}
