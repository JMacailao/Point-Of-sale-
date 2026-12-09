# POS – native Flutter app

A native Android app for the same POS system as the website. It signs in with
**Firebase Authentication** and reads/writes the same **Supabase** database, so
accounts, stores, products and sales are shared with the website.

Included screens: Login, Forgot password, Create a store account, Dashboard,
Cashier (checkout, payment, receipt + share), Products (list, add, edit,
archive) and Today's Menu (pick products, save, share the link). A user only
sees the screens their access allows — a cashier-only user sees just Cashier.
Everything else (users, reports, inventory, expenses, settings) stays on the website.

## Download

Releases → **flutter-apk-latest** → `POS-Flutter.apk`. It is built by
`.github/workflows/flutter-apk.yml` on every push to `main` that touches `flutter-app/`.

## Build locally

```bash
cd flutter-app
flutter pub get
./tool/prepare_android.sh   # generates android/ (not committed)
flutter build apk --release
```

Settings (Firebase API key, Supabase URL and publishable key) are in `lib/config.dart`.
Sign-in uses the Firebase Auth REST API, so no `google-services.json` is needed.
If the Firebase API key is restricted to websites (HTTP referrers), allow Android
apps too, or sign-in fails with "API key not valid".

`tool/debug.keystore` is a throwaway signing key (password `android`) so every
build installs over the previous one; use your own key for a Play Store release.
