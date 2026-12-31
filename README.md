# GalaxyThuo POS

[![Release](https://img.shields.io/badge/version-1.0.3-D97706.svg)](docs/CHANGELOG.md)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg?logo=flutter)](https://flutter.dev)
[![License](https://img.shields.io/badge/license-Proprietary-black.svg)]()
[![Offline-First](https://img.shields.io/badge/architecture-Offline--First-success.svg)]()

A modern, fast, and resilient offline-first mobile **Point of Sale (POS)** tailored for **bars, lounges, and restaurants**.

Built with a **Warm Amber & Charcoal** design language (supporting **Light**, **Dark**, and **System** themes), GalaxyThuo delivers instant transaction speeds, real-time inventory management, **M-Pesa Daraja STK Push**, thermal receipt printing, and seamless cloud synchronization with Supabase.

---

## Key Features & Capabilities

### Offline-First Architecture
- **Zero-Downtime Selling:** Complete sales, generate receipts, and manage catalog items even during complete internet outages.
- **Drift SQLite Local Storage:** Local relational database (`galaxythuo.sqlite`) providing reactive UI streaming and instantaneous read/write operations.
- **Intelligent Bidirectional Sync:** Automatically queues unsynced orders and pushes them to Supabase once connectivity returns; pulls remote catalog updates with user-scoped isolation (`user_id`) and tombstone deletion safety.

### Refined UI & Bar/Restaurant Experience
- **Light & Subtle Dark Mode:** Warm Stone (`#F8F7F4`) for daytime service and subtle Zinc-Charcoal (`#18181B`) for dimly lit evening bar shifts, configurable in **Settings → Appearance**.
- **Grid & Excel-Style List View:** Toggle between visual product cards and a compact `NO | ITEM | STOCK | PRICE | +` table view on the Sell screen.
- **Tap-Anywhere Add to Cart:** Tap anywhere on a product card or table row to add items immediately with haptic feedback and live `Nx` cart badges.
- **Custom Visual Identity:** Golden-amber cocktail & galaxy emblem on warm charcoal (`#1C1917`), adaptive launcher icons, and portrait/landscape splash screens.

### Inventory & Catalog Management
- **Bar & Restaurant Categories:** Centralized in `lib/core/constants/app_categories.dart` covering **Food**, **Beer**, **Spirits**, **Wine**, **Cocktails**, and **Soft Drinks**.
- **Live Stock Tracking & Low Stock Alerts:** Real-time stock decrementing, concurrency safeguards, and low-stock quick filters.
- **Seed Script Included:** Ready-to-run idempotent SQL seed script in `docs/seed_inventory.sql` for Thuo Galaxy Ltd's price list.
- **Barcode Camera Scanner:** Integrated Google ML Kit barcode scanning with camera autofocus and manual entry fallback.

### Checkout, M-Pesa Daraja STK Push & Multi-Tender Flow
- **M-Pesa Daraja Integration:** Initiate Lipa Na M-Pesa Online STK Push prompts (`CustomerPayBillOnline` for Paybill or `CustomerBuyGoodsOnline` for Till) securely via **Supabase Edge Functions** (`mpesa-stk-push`, `mpesa-stk-query`, `mpesa-callback`), with automatic status polling and manual M-Pesa fallback.
- **Multi-Method Tender:** Supports **Cash**, **M-Pesa**, and **Card**.
- **Configurable VAT / Tax:** Toggle tax calculations on or off and configure custom tax rates from Settings.

### Receipts, Analytics & Multi-Staff Security
- **Thermal Printing & Digital Receipts:** 58mm/80mm ESC/POS PDF printing via Android PrintManager and one-tap WhatsApp/share receipts.
- **Executive Analytics & Profit Margins:** Real-time revenue KPI tiles, payment distribution, category charts, ranked best-sellers, expense tracking, and CSV/PDF exports.
- **PIN-Protected Access:** Store Owner and Cashier permission tiers with salted SHA-256 PIN hashing in `FlutterSecureStorage`.

### In-App OTA Updates & Telemetry
- **Over-The-Air (OTA) Updates:** Automatic update detection via Supabase `app_versions` + public `releases` Storage bucket.
- **Tiered Error Telemetry:** Categorized diagnostic tracking routed to Supabase `app_crashes` and Sentry.

---

## Technology Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | [Flutter](https://flutter.dev) (Dart 3.x) |
| **State Management** | [Flutter Riverpod](https://riverpod.dev) |
| **Local Database** | [Drift](https://drift.simonbinder.eu) (SQLite) with `sqlite3_flutter_libs` |
| **Cloud Backend** | [Supabase](https://supabase.com) (PostgreSQL, Auth, Storage, Edge Functions) |
| **Payments** | Safaricom M-Pesa Daraja API (via Supabase Edge Functions) |
| **Navigation** | [GoRouter](https://pub.dev/packages/go_router) |
| **Barcode Vision** | [Google ML Kit / Mobile Scanner](https://pub.dev/packages/mobile_scanner) |
| **Printing & PDF** | `pdf` & `printing` packages |
| **Telemetry** | [Sentry](https://sentry.io) & Supabase Telemetry |

---

## Getting Started

### Prerequisites
- Flutter SDK `^3.12.2` or later
- Android Studio / VS Code with Flutter extensions
- Android device or emulator (Android 8.0+ / API 26+)

### Running Locally
1. Clone the repository:
   ```bash
   git clone https://github.com/Geraldk42/GalaxyThuo.git
   cd GalaxyThuo
   ```
2. Install dependencies and generate Drift code:
   ```bash
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```
3. Ensure `.env.json` is present at the project root (gitignored):
   ```json
   {
     "SUPABASE_URL": "https://nltcamurpyqbapiyfgsg.supabase.co",
     "SUPABASE_ANON_KEY": "<YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY>",
     "SENTRY_DSN": ""
   }
   ```
4. Run the app:
   ```bash
   flutter run --dart-define-from-file=.env.json
   ```

### Database & M-Pesa Edge Functions Setup
1. In your Supabase **SQL Editor**, run **Section 2 & 3** (lines 70+) of `docs/schema.sql`.
2. Run `docs/seed_inventory.sql` to seed the initial 72-item price list.
3. Create a **public** Storage bucket named `releases` for OTA APK updates.
4. Deploy the M-Pesa Daraja Edge Functions (`supabase/functions/mpesa-stk-push`, `mpesa-stk-query`, `mpesa-callback`) and configure your `MPESA_*` secrets via `supabase secrets set`.

---

## Building & Releasing
```bash
flutter build apk --release --target-platform android-arm64 --dart-define-from-file=.env.json
```
Or push a `v*` git tag (`git tag v1.0.3 && git push origin main --tags`) to trigger the automated CI/CD pipeline in `.github/workflows/build-and-release.yml`.
