import SwiftUI

/// 1.6.2: home tab of a service provider account (no pet needed).
@MainActor
final class BusinessHomeViewModel: ObservableObject {
    @Published private(set) var business: Business?
    @Published private(set) var loading = true
    @Published private(set) var failed = false
    private let repo: BusinessRepository
    init(repo: BusinessRepository = ExploreEnvironment.shared.businesses) { self.repo = repo }

    func load(uid: String) async {
        guard !uid.isEmpty else { return }
        do { business = try await repo.mine(uid: uid); failed = false } catch { failed = true }
        loading = false
    }

    static func status(_ b: Business) -> String { !b.reviewed ? t("Under review") : b.isLive ? t("Live") : t("Hidden") }
    static func statusText(_ b: Business) -> String {
        if !b.reviewed { return t("We review your business within 2 working days, then it shows in Explore.") }
        if !b.isLive { return t("Hidden: choose a plan to show it again.") }
        if let paid = b.paidUntil, paid > Format.nowMs() {
            return t("{plan} plan until {date}", ["plan": b.plan == "pro" ? "Pro" : "Basic", "date": Format.date(paid)])
        }
        return t("Shown in Explore. Free until {date}.", ["date": Format.date(b.freeUntil)])
    }
}

struct BusinessHomeView: View {
    @EnvironmentObject private var session: SessionStore
    @StateObject private var vm = BusinessHomeViewModel()
    @State private var addPet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if vm.loading { ProgressView().frame(maxWidth: .infinity).padding(.top, 40) }
                    if vm.failed { Text(t("Check your internet and try again.")).foregroundStyle(Theme.no) }
                    if !vm.loading {
                        if let b = vm.business { statusCard(b); steps(b) } else { emptyCard }
                    }
                    if session.pets.isEmpty {
                        Button { addPet = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "heart").font(.system(size: 22))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(t("Do you have a pet too?")).font(.system(size: 16, weight: .bold))
                                    Text(t("Add it any time to swipe and chat. Optional.")).font(.system(size: 13)).foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                Image(systemName: "chevron.forward").foregroundStyle(Theme.muted)
                            }
                            .padding(14).background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain).padding(.top, 6).accessibilityIdentifier("provider-add-pet")
                    }
                }
                .padding(.horizontal, 18).padding(.bottom, 30)
            }
            .navigationTitle(t("My business"))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Text(t("Service provider account")).font(.system(size: 12, weight: .bold)).padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Theme.honeySoft).clipShape(Capsule())
                }
            }
            .task { await vm.load(uid: session.uid) }
            .onAppear { Task { await vm.load(uid: session.uid) } }
            .refreshable { await vm.load(uid: session.uid) }
            .sheet(isPresented: $addPet) { AddPetView(closable: true) }
        }
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(t("List your pet business")).font(.system(size: 22, weight: .heavy))
            Text(t("Vets, groomers, pet shops, walkers, trainers and boarding: get found by pet owners in Egypt. Free for 2 months."))
                .font(.system(size: 16))
            NavigationLink { MyBusinessView(signup: true) } label: {
                Label(t("List my business"), systemImage: "storefront").font(.system(size: 16, weight: .bold))
                    .frame(maxWidth: .infinity).frame(height: 52).background(Theme.honey).clipShape(Capsule())
            }
            .buttonStyle(.plain).padding(.top, 6).accessibilityIdentifier("list-business")
        }
        .padding(16).background(Theme.honeySoft).overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.honey, lineWidth: 1.5))
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private func statusCard(_ b: Business) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(b.name).font(.system(size: 22, weight: .heavy))
                    Text(t(b.type) + " · " + b.area).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(BusinessHomeViewModel.status(b)).font(.system(size: 12, weight: .heavy)).foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(!b.reviewed ? Theme.ink : b.isLive ? Theme.ok : Theme.no).clipShape(Capsule())
            }
            Text(BusinessHomeViewModel.statusText(b)).font(.system(size: 15))
            HStack(spacing: 8) {
                NavigationLink { MyBusinessView() } label: {
                    Text(t("Edit details")).font(.system(size: 15, weight: .heavy)).frame(maxWidth: .infinity).frame(height: 44)
                        .overlay(Capsule().stroke(Theme.ink, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
                NavigationLink { BusinessView(id: b.id) } label: {
                    Text(b.isLive ? t("See listing") : t("Preview")).font(.system(size: 15, weight: .heavy)).frame(maxWidth: .infinity).frame(height: 44)
                        .background(Color.white).clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 6)
        }
        .padding(16).background(Theme.honeySoft).overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.honey, lineWidth: 1.5))
        .clipShape(RoundedRectangle(cornerRadius: 22)).accessibilityIdentifier("business-status")
    }

    private func steps(_ b: Business) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(t("To show up better")).font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.muted).padding(.top, 6)
            VStack(spacing: 0) {
                step(true, t("Basic details and phone"), nil)
                Divider()
                step(b.lat != nil, t("Location on the map"), b.lat != nil ? nil : t("Add it so owners get exact directions."))
                Divider()
                step(b.verified, t("Send verification papers"), b.verified ? nil : t("Syndicate card or commercial register, for the \"Verified\" badge."))
                Divider()
                step(!b.about.trimmingCharacters(in: .whitespaces).isEmpty, t("Describe what you offer"),
                     b.about.trimmingCharacters(in: .whitespaces).isEmpty ? t("A short line helps owners choose you.") : nil)
            }
            .background(Color.white).overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            NavigationLink { MyBusinessView() } label: { Text(t("Plans and payments")).font(.system(size: 15, weight: .bold)) }
                .frame(maxWidth: .infinity).padding(.top, 6)
        }
    }

    private func step(_ done: Bool, _ title: String, _ text: String?) -> some View {
        HStack(spacing: 12) {
            if done {
                Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(.white)
                    .frame(width: 28, height: 28).background(Color(hex: 0x1D6B45)).clipShape(Circle())
            } else {
                Circle().stroke(Theme.muted, lineWidth: 2).frame(width: 28, height: 28)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .bold))
                if let text { Text(text).font(.system(size: 13)).foregroundStyle(Theme.muted) }
            }
            Spacer()
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
    }
}
