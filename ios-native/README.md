# PawMatch for iPhone (Swift)

The native iPhone app of PawMatch, written in **Swift + SwiftUI** with an **MVVM** architecture.
It uses the same Supabase database (and its security rules) and the same Cloudinary photo account as the rest of PawMatch.

Version 2.0.0, **stage 1**: sign in / sign up, pet form, Discover (swipe, like/pass, gallery, match),
Liked you, Chats and chat, pet profile, owner profile (view, edit, who can see it, report, block), Profile and settings,
English / Arabic with right-to-left, unit tests.
Next stages: Explore (services, places, guides, community), bookings, business, plans, notifications, realtime chat.

## Architecture

```
PawMatch/
  App/          PawMatchApp (entry, language, right-to-left), RootView (signed out / no pet / tabs), SessionStore
  Core/         Config (public keys), L10n (English/Arabic), Theme, Validation, Formatters
  Models/       Pet, Match, Message, UserProfile, OwnerProfile (Decodable, snake_case keys)
  Data/         Repositories.swift: one protocol per area + AppEnvironment (dependency injection)
                SupabaseRepositories.swift: the real versions (Supabase + Cloudinary)
  Features/     one folder per feature: <Feature>View (SwiftUI) + <Feature>ViewModel (ObservableObject)
    Auth, Onboarding, Discover, LikedYou, Chats, Pet, Owner, Profile
  Shared/       reusable views (buttons, chips, FlowLayout, photos, empty states) and ImageTools
  Resources/    ar.json (Arabic texts), Assets (app icon)
PawMatchTests/  ViewModel tests with fake repositories (no internet needed)
```

Rules:
- **Views** only show state and send user actions to their ViewModel. No database calls in views.
- **ViewModels** (`@MainActor`, `ObservableObject`) hold screen state and logic. They depend on **protocols**, never on Supabase directly.
- **Repositories** are the only place that talks to Supabase or Cloudinary.
- `AppEnvironment.shared` builds the real repositories. Tests pass fakes to the same ViewModels.

## Build

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
brew install xcodegen
cd ios-native
xcodegen generate
open PawMatch.xcodeproj
```

On GitHub (free, no Mac needed): Actions → **Build and test iPhone app (Swift)** → Run workflow.
It runs the unit tests on the iPhone simulator and makes `ios-swift-ipa`, an unsigned iPhone file.
You can install it on your own iPhone with Sideloadly and a free Apple ID (reinstall every 7 days).
TestFlight / App Store needs a paid Apple Developer account.

## Notes
- Requires iOS 16 or later.
- The bundle ID is `com.pawmatch.app`.
- `Config.swift` holds the Supabase **publishable** key and the Cloudinary unsigned preset. Both are public by design, and the database rules protect the data. Never put a `service_role` key in the app.
