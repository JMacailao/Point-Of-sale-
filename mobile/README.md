# POS System — React Native app

A phone app for the POS, built with Expo (React Native + TypeScript). It uses the **same
accounts and the same data** as the website: Firebase Authentication for login and the same
Supabase database functions, which check every request and decide what each role may do.
Nothing in the database changes.

| Screen | What it does |
|---|---|
| Login | Email + password, **native Google sign-in**, forgot password |
| Sign up | New account with its own store (email or Google) |
| Dashboard | Today's sales, cash vs. non-cash, low stock, recent sales, best sellers |
| Cashier | Search products, cart, discounts (within the role's limit), tax, cash / GCash / Maya / card, change |
| Products | Search the catalog with price and stock |
| Sales | Latest sales and full sale details |
| Account | Profile, switch store, sign out |

Tabs a role cannot use are hidden (a Cashier sees Cashier, Products, Sales and Account).
Product editing, stock, staff, expenses, reports, settings, receipt printing and barcode scanning
stay on the website / existing Android app for now.

## Run it

Google sign-in uses native code, so the app runs in a **development build**, not Expo Go.

```bash
cd mobile
npm install
cp .env.example .env.local   # then fill in EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID
npx expo run:android         # needs Android Studio / an Android device
```

**Download:** every push to `mobile/` builds an APK on GitHub (workflow *Build React Native APK*) and
publishes it under **Releases → mobile-apk-latest** as `POS-Mobile.apk`. Set the repository variable
`GOOGLE_WEB_CLIENT_ID` to turn on Google sign-in in that build.

Or build in the cloud with EAS (no Android Studio needed):

```bash
npx eas-cli@latest build --platform android --profile preview   # installable APK
```

## Google sign-in setup (one time)

1. **Firebase → Authentication → Sign-in method → Google → Enable.** Copy the
   **Web client ID** from *Web SDK configuration* into `EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID`.
2. **Firebase → Project settings → Add app → Android**, package name `com.pointofsale.mobile`,
   and add the **SHA-1** of the key that signs the app (`./gradlew signingReport` for local
   builds, or `npx eas-cli credentials` for EAS builds). Without it Google returns
   `DEVELOPER_ERROR`.
3. iOS only: add an iOS app in Firebase and put its reversed client ID in `app.json`
   (`iosUrlScheme`, currently a placeholder).

Supabase already accepts Firebase logins (README in the repository root, step 2).

## Checks

```bash
npm run typecheck
npm run lint
```

## Layout

```
src/app/            screens (Expo Router: one file per screen)
  (auth)/           login, sign-up, forgot password
  (app)/            tabs: dashboard, cashier, products, sales, account
  sale/[id].tsx     sale details
  finish-store.tsx  new Google account: create the store
  web-setup.tsx     first-time setup is done on the website
src/lib/            Firebase, Supabase calls, session, cart arithmetic
src/components/     shared UI
```
