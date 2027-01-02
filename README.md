# DukaFlow POS

[![Release](https://img.shields.io/badge/version-1.0.11-D97706.svg)](docs/CHANGELOG.md)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg?logo=flutter)](https://flutter.dev)
[![License](https://img.shields.io/badge/license-Proprietary-black.svg)]()
[![Offline-First](https://img.shields.io/badge/architecture-Offline--First-success.svg)]()

A customizable, offline-first SaaS **Point of Sale (POS) & Multi-Shop Inventory** platform for retail businesses, warehouses, bars, lounges, and restaurants.

Built with **dynamic per-business brand theming** (supporting **Light**, **Dark**, and **System** modes), **DukaFlow** delivers instant transaction speeds, multi-shop & warehouse stock dispatch with full paper trails, **M-Pesa Daraja STK Push**, thermal & A4 PDF printing, and seamless cloud synchronization with Supabase.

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

### Multi-Tenant SaaS Onboarding & Brand Theming
- **2-Step Store Owner Onboarding:** Configure your Business Name, Brand Color Theme, Main Store (Warehouse), and Retail Shops in seconds.
- **Synced Brand Identity:** Your chosen business name and brand color (`store_profiles`) sync to your Store Owner account so logging in on a new device applies your theme automatically across all screens.

### Multi-Shop, Warehouse Dispatch & Paper Trail
- **Warehouse-Only Main Store & Retail Shops:** Receive bulk stock into a central Main Store (Warehouse) and dispatch to retail branches (`shops` & `shop_inventory`).
- **2-Step Dispatch & Receive Workflow (`stock_transfers`):** Cashiers can request multiple items, Store Owners can approve, partially fulfill, or dispatch directly, and destination cashiers confirm receipt — logging requestor, approver, dispatcher, receiver, and timestamps.
- **Strict Cashier Shop Scoping:** Cashiers can only log in to their assigned shop, and every order records which shop and staff member served it.
- **Owner Stock Consumption & Biometric Audit:** Log personal/staff stock usage from any shop or warehouse, verified via device Biometrics (`local_auth`) or Owner PIN.
- **Printable Audit Vouchers & Reports:** Print **80mm Thermal Vouchers**, **A4 PDF Audit Reports**, or share PDFs for Stock Transfers, Dispatches, and Owner Stock Consumptions.

### Inventory & Catalog Management
- **Custom & Built-In Categories:** Start with built-in categories in `lib/core/constants/app_categories.dart` or create custom categories (`product_categories`) directly when adding/editing products.
- **Live Stock Tracking & Low Stock Alerts:** Real-time per-shop stock decrementing, concurrency safeguards, and low-stock quick filters.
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
     "SUPABASE_URL": "https://<your-project-ref>.supabase.co",
     "SUPABASE_ANON_KEY": "<YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY>",
     "SENTRY_DSN": ""
   }
   ```
4. Run the app:
   ```bash
   flutter run --dart-define-from-file=.env.json
   ```

### Database & M-Pesa Edge Functions Setup
1. In your Supabase **SQL Editor**, run **Section 2 & 3** of `docs/schema.sql` and apply the migrations in `supabase/migrations/` (including `20261231210000_add_staff_members.sql`, `20270101210000_multi_shop_transfers_consumption.sql`, and `20270102110000_dukaflow_saas_warehouse_dispatch.sql`).
2. Create a **public** Storage bucket named `releases` for OTA APK updates.
3. Deploy the M-Pesa Daraja Edge Functions (`supabase/functions/mpesa-stk-push`, `mpesa-stk-query`, `mpesa-callback`) and configure your `MPESA_*` secrets via `supabase secrets set`.

---

## Building & Releasing
```bash
flutter build apk --release --target-platform android-arm64 --dart-define-from-file=.env.json
```
Or push a `v*` git tag (`git tag v1.0.11 && git push origin main --tags`) to trigger the automated CI/CD pipeline in `.github/workflows/build-and-release.yml`.
