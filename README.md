# FoodFlow

A food delivery app built with Flutter and Firebase — browse restaurants, build a cart,
check out, and track the order to the door. Ships with a separate web admin panel for
restaurant owners and platform staff.

> Portfolio project. The payment integration runs in **demo mode**: it builds real-format
> Payme/Click redirect URLs but has no merchant account or payment backend behind it.
> See [Payments](#payments) for what a production wiring would look like.

## Screenshots

| Home | Restaurant | Cart |
| :--: | :--------: | :--: |
| ![Home](docs/screenshots/home.png) | ![Restaurant](docs/screenshots/restaurant.png) | ![Cart](docs/screenshots/cart.png) |

| Checkout | Order tracking | Admin panel |
| :------: | :------------: | :---------: |
| ![Checkout](docs/screenshots/checkout.png) | ![Tracking](docs/screenshots/tracking.png) | ![Admin](docs/screenshots/admin.png) |

## Features

**Customer app**

- **Catalog** — restaurants and dishes streamed from Firestore, with search and category filters.
- **Cart** — quantity editing, per-restaurant validation, animated fly-to-cart transitions, and a
  floating cart button with a live badge. Cart contents survive app restarts.
- **Checkout** — delivery address, contact details, and a choice of cash on delivery or an online
  gateway (Payme / Click).
- **Order tracking** — live status updates (`placed → preparing → on the way → delivered`) driven by
  a Firestore listener, plus full order history.
- **Map & location** — OpenStreetMap tiles via `flutter_map`, device geolocation, and reverse
  geocoding to pre-fill the delivery address.
- **Accounts** — Firebase email/password auth with email verification, anonymous fallback for
  browsing, editable profile, and favourites.
- **Localization** — English and Russian, switchable at runtime and persisted.
- **Offline-tolerant startup** — if Firebase can't be reached, the app still launches on bundled
  seed data with sign-in disabled instead of showing an error screen.

**Admin panel** (separate web entry point)

- Role-based access with two tiers: `super` (full platform access) and `restaurant`
  (scoped to a single restaurant).
- CRUD for restaurants, dishes, and orders; super-admins additionally manage the admin roster.
- Dish images uploaded to ImgBB from the browser.
- Roles are enforced in [`firestore.rules`](firestore.rules), not just in the UI — a restaurant
  admin cannot read another restaurant's orders or move a dish between restaurants.

## Tech stack

| Area | Choice |
| --- | --- |
| Framework | Flutter (Dart SDK ^3.11.5) |
| State management | `provider` (ChangeNotifier) |
| Auth | Firebase Auth (email/password + anonymous) |
| Database | Cloud Firestore |
| Hosting | Firebase Hosting (admin panel) |
| Maps | `flutter_map` + `latlong2`, `geolocator`, `geocoding` |
| Local storage | `shared_preferences` |
| Image hosting | ImgBB REST API |
| Fonts | `google_fonts` — Baloo 2 (display) + Nunito (body) |

## Project layout

```
lib/
├── main.dart              # customer app entry point
├── admin_main.dart        # admin panel entry point (web)
├── models.dart            # domain models
├── theme.dart             # design tokens
├── admin/                 # admin panel screens
├── l10n/                  # EN/RU strings
├── providers/             # ChangeNotifier state (auth, cart, orders, …)
├── screens/               # customer-facing screens
├── services/              # Firestore repositories, image upload, payments
└── widgets/               # shared UI components
test/                      # unit + widget tests
firestore.rules            # security rules (source of truth for permissions)
```

## Getting started

### Prerequisites

- Flutter SDK with Dart ^3.11.5 (`flutter --version`)
- A Firebase project with **Authentication** (Email/Password) and **Cloud Firestore** enabled
- [FlutterFire CLI](https://firebase.google.com/docs/flutter/setup) — `dart pub global activate flutterfire_cli`

### 1. Clone and install dependencies

```bash
git clone https://github.com/<your-username>/foodflow.git
cd foodflow
flutter pub get
```

### 2. Connect your Firebase project

Firebase configuration is git-ignored, so you need to generate your own:

```bash
flutterfire configure
```

This writes `lib/firebase_options.dart` and `android/app/google-services.json`. If you'd rather
fill them in by hand, copy the templates instead:

```bash
cp lib/firebase_options.example.dart lib/firebase_options.dart
cp android/app/google-services.example.json android/app/google-services.json
cp .firebaserc.example .firebaserc
```

Then deploy the security rules:

```bash
firebase deploy --only firestore:rules
```

### 3. Add your API keys

```bash
cp lib/secrets.example.dart lib/secrets.dart
```

Open `lib/secrets.dart` and set `imgbbApiKey` to a free key from
[api.imgbb.com](https://api.imgbb.com/) (needed only for uploading dish images from the admin
panel). Leave `kPaymentDemoMode = true` unless you have a real merchant account.

### 4. Run

```bash
# customer app
flutter run

# admin panel (web)
flutter run -d chrome -t lib/admin_main.dart
```

### 5. Grant yourself admin access

Sign up in the app, verify your email, then create a document in the `admins` collection with
your **email address as the document ID**:

```json
{ "role": "super" }
```

For a restaurant-scoped admin use `{ "role": "restaurant", "restaurantId": "<restaurant-doc-id>" }`.

## Tests

```bash
flutter test
```

Covers domain models, cart pruning, order lifecycle, filtering, locale handling, location
resolution, persistence, delivery/payment calculation, and the admin dishes flow.

## Deployment

The admin panel builds to a static bundle and deploys to Firebase Hosting:

```bash
flutter build web -t lib/admin_main.dart -o build/admin
firebase deploy --only hosting
```

## Payments

Checkout supports cash on delivery and two Uzbek gateways, Payme and Click. `kPaymentDemoMode`
in `lib/secrets.dart` is `true` by default: the app builds redirect URLs in the providers' real
format, but with placeholder merchant IDs, and lets you mark a payment paid or failed by hand to
exercise the rest of the flow.

Going live would mean registering a merchant account, replacing the IDs, and standing up a
Merchant API backend (Payme `CheckPerformTransaction` / `CreateTransaction` / `PerformTransaction`;
Click `Prepare` / `Complete` callbacks) that flips `paymentStatus` server-side. The Firestore rule
that currently lets a customer set their own order's `paymentStatus` is annotated as a demo-only
allowance and would be removed at that point.

## Security notes

The following are git-ignored and never committed:

- `lib/secrets.dart` — ImgBB key and merchant IDs
- `lib/firebase_options.dart`, `android/app/google-services.json`, `.firebaserc` — Firebase project config
- `*.jks`, `*.keystore`, `key.properties` — Android signing material
- `.env*` — local environment files

Firestore is deny-by-default: every collection is explicitly allowlisted in `firestore.rules`, and
anything unmatched falls through to `allow read, write: if false`.

## License

Released under the MIT License.
