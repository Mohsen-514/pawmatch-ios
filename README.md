# PawMatch (iPhone + Android)

PawMatch is a Bumble-style app for pet owners in Egypt: swipe to find playmates for your pet, chat after a match, book groomers and vets, and find pet-friendly places, guides and a community feed. English and Arabic (right-to-left).

This is a **public copy of the code, version 1.6.0**, for review. Development happens in a private repository.

## One codebase for both phones

The app is built with **Expo SDK 54 / React Native 0.81** and **expo-router**. The same code makes the iPhone app and the Android app. There is no separate iOS code to write. Expo creates the native `ios/` project when you build.

| Part | Where |
|---|---|
| Screens (each file is a page) | `app/` |
| Shared UI, translations (`ar.ts`), data helpers | `src/` |
| Database calls (Supabase) | `src/lib/api.ts` |
| Database tables and security rules (Postgres, row-level security) | `supabase/*.sql` |
| iPhone settings (bundle ID `com.pawmatch.app`, permission texts) | `app.json` → `ios` |
| iPhone build and test on GitHub | `.github/workflows/build-ios.yml` |
| iPhone simulator test (Maestro) | `.maestro/ios/smoke.yaml` |

## Build the iPhone app

**On GitHub (free, no Mac needed).** Go to Actions → "Build and test iPhone app" → Run workflow. It makes:
- `ios-simulator-app`, for the iPhone simulator on a Mac;
- `ios-ipa`, an **unsigned** real-iPhone file. You can install it on your own iPhone with Sideloadly or AltStore and a free Apple ID (it has to be reinstalled every 7 days).

**On a Mac:**
```sh
npm install
npx expo prebuild --platform ios
npx expo run:ios            # simulator
```

To publish on TestFlight or the App Store, you need an Apple Developer account. Then run `eas build --platform ios --profile production`.

## Notes
- `src/supabase-config.ts` has the Supabase **publishable** key and the Cloudinary unsigned preset. Both are public by design because they ship inside the app. The row-level security rules in `supabase/` protect the data. Never put a `service_role` key in the app.
- Free Apple IDs can't sign push notifications. Appointment reminders are local notifications, so they still work.
