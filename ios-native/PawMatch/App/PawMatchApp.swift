import SwiftUI

@main
struct PawMatchApp: App {
    @StateObject private var session = SessionStore()
    @StateObject private var lang = L10n.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
                .environmentObject(lang)
                // Arabic turns the whole layout right-to-left at once (no restart).
                .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
                .environment(\.locale, Locale(identifier: lang.code))
                .id(lang.code)
                .tint(Theme.ink)
                .preferredColorScheme(.light)
                .onAppear { session.start() }
        }
    }
}

/// Signed out → sign-in. No pet yet → pet form. Otherwise the tabs.
struct RootView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        Group {
            if !session.ready {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if session.user == nil {
                AuthView()
            } else if let error = session.loadError, session.pets.isEmpty {
                ErrorStateView(message: error) { Task { await session.reload() } }
            } else if session.pets.isEmpty && !session.isProvider {
                AddPetView()
            } else if session.showOwnerIntro {
                OwnerIntroView()
            } else {
                MainTabView()
            }
        }
        .background(Theme.bg)
    }
}

struct MainTabView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        TabView {
            // 1.6.2: service providers open on "My business"; swiping and chats appear once they add a pet
            if session.isProvider {
                BusinessHomeView()
                    .tabItem { Label(t("My business"), systemImage: "storefront") }
            }
            if !session.pets.isEmpty {
                DiscoverView()
                    .tabItem { Label(t("Discover"), systemImage: "square.stack.fill") }
                LikedYouView()
                    .tabItem { Label(t("Liked you"), systemImage: "heart") }
                ChatsView()
                    .tabItem { Label(t("Chats"), systemImage: "bubble.left.and.bubble.right") }
            }
            ExploreView()
                .tabItem { Label(t("Explore"), systemImage: "safari") }
            ProfileView()
                .tabItem { Label(t("Profile"), systemImage: "person") }
        }
    }
}
