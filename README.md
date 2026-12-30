# Mautamu POS

[![Release](https://img.shields.io/badge/version-1.1.2-FF1493.svg)](CHANGELOG.md)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg?logo=flutter)](https://flutter.dev)
[![License](https://img.shields.io/badge/license-Proprietary-black.svg)]()
[![Offline-First](https://img.shields.io/badge/architecture-Offline--First-success.svg)]()

A modern, fast, and resilient offline-first mobile **Point of Sale (POS)** designed for confectionery shops, bakeries, sweet boutiques, and retail merchants. 

Built with a sophisticated pink design language, Mautamu delivers instant transaction speeds, real-time inventory management, thermal receipt printing, and seamless cloud synchronization with Supabase.

---

## Key Features & Capabilities

### Offline-First Architecture
- **Zero-Downtime Selling:** Complete sales, generate receipts, and manage catalog items even during complete internet outages.
- **Drift SQLite Local Storage:** Robust local relational database (`mautamu.sqlite`) providing reactive UI streaming and instantaneous read/write operations.
- **Intelligent Bidirectional Sync:** Automatically queues unsynced orders and pushes them to Supabase once connectivity returns; pulls remote catalog updates with tombstone deletion safety.

### Refined UI & Brand Experience
- **Apple Industrial Design:** Built on Apple Parchment (`#F5F5F7`), 1px hairline borders (`#E5E5EA`), Apple Inset-Grouped cards, and sleek SF Pro/Inter tabular typography.
- **Floating Cart Bar:** Apple Pay-style floating charcoal pill (`#1D1D1F`) with live item counts, total price, and smooth transitions.
- **Custom Visual Identity:** 3D pulled-candy ribbon emblem in signature Sweet Pink (`#FF1493`), adaptive launcher icons, and an instantaneous native cold-boot launch screen (0ms artificial delay).
- **Responsive Viewports:** Adaptive layout dynamically tuned for all mobile screen sizes (including large 6.7" displays) without text clipping.

### Inventory & Catalog Management
- **Live Stock Tracking:** Real-time stock decrementing with concurrency safeguards to prevent overselling.
- **Low Stock Alerts:** Visual warning indicators and quick-filter chips for items at or below low-stock thresholds.
- **Full-Width Search & Filters:** Fast client-side searching by name and category filtering across Candy, Ice Cream, Cakes, and Soft Drinks.
- **Barcode Camera Scanner:** Integrated Google ML Kit barcode scanning with camera autofocus, manual entry fallback, and instant cart additions.

### Checkout & Multi-Tender Flow
- **Multi-Method Tender:** Supports **Cash** (with automatic tender and change computation), **M-Pesa**, and **Card**.
- **Configurable VAT / Tax:** Toggle tax calculations on or off and configure custom tax percentages directly from Settings.
- **Targeted POS Haptics:** Subtle, tactile vibration feedback strictly focused on high-value actions (barcode detection, PIN entry, and sale completion).

### Receipts & Accounting Exports
- **Thermal Printing:** Direct ESC/POS printing via Android PrintManager for Bluetooth, USB, and network thermal printers.
- **Digital Receipts:** One-tap PDF generation and WhatsApp text/document sharing for paperless transactions.
- **Executive Analytics:** Real-time revenue KPI tiles, payment method distribution, and ranked best-sellers.
- **Accounting Exports:** Date-filtered sales reporting with one-tap CSV (Excel) and formatted PDF summaries.

### Multi-Staff Security & Operator Roles
- **PIN-Protected Access:** Role-based access control with Store Owner and Cashier permission tiers.
- **Cryptographic Security:** Salted SHA-256 PIN hashing stored in hardware-backed `FlutterSecureStorage`.
- **Manager Override:** Store Owners can unlock restricted areas (Reports, Settings, Product Deletion) on the fly.

### In-App OTA Updates & Telemetry
- **Over-The-Air (OTA) Updates:** Automatic update detection via Supabase Storage with in-app APK downloading and installation.
- **Tiered Error Telemetry:** Categorized diagnostic tracking (Fatal, Error, Warning, Info) routed to Supabase and Sentry.

---

## Technology Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | [Flutter](https://flutter.dev) (Dart 3.x) |
| **State Management** | [Flutter Riverpod](https://riverpod.dev) |
| **Local Database** | [Drift](https://drift.simonbinder.eu) (SQLite) with `sqlite3_flutter_libs` |
| **Cloud Backend** | [Supabase](https://supabase.com) (PostgreSQL, Auth, Storage) |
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
   git clone https://github.com/Geraldk42/Mautamu.git
   cd mautamu
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Prepare your `.env.json` secrets configuration file in the project root:
   ```json
   {
     "SUPABASE_URL": "https://your-project.supabase.co",
     "SUPABASE_ANON_KEY": "your-anon-key",
     "SENTRY_DSN": "your-sentry-dsn"
   }
   ```
4. Run the project:
   ```bash
   flutter run --dart-define-from-file=.env.json
   ```

---

## Building for Release

To compile a release APK split by device architecture:
```bash
flutter build apk --dart-define-from-file=.env.json --release --split-per-abi
```
The optimized 64-bit production binary will be located at:
```text
build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

For complete instructions on CI/CD deployment, GitHub Actions workflows, and Supabase OTA configuration, refer to the [Release and Deployment Guide](RELEASE_AND_DEPLOYMENT_GUIDE.md).

---

## Documentation & Resources

- [Changelog & Version History](CHANGELOG.md)
- [Release and Deployment Guide](RELEASE_AND_DEPLOYMENT_GUIDE.md)
- [Full POS Architectural Documentation](mautamu_pos_documentation.md)
- [Database Schema Specification](schema.sql)
- [Design Specifications & Assets](docs/design/)
