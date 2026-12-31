# GalaxyThuo POS — Bar & Restaurant Adaptation Checklist

Adaptation of Mautamu POS (offline-first Flutter + Drift SQLite + Supabase) for **GalaxyThuo** (bar & restaurant industry, selling food & alcohol, supporting both **Light** and **Dark** mode).

---

## 1. Environment & Backend Isolation
- [x] Create `.env.json` with new Supabase project credentials (`https://<your-project-ref>.supabase.co`) — *gitignored*
- [x] Update `docs/schema.sql` `public.products` `CHECK` constraint from `('candy', 'ice_cream', 'cake', 'soft_drink')` to `('food', 'beer', 'spirits', 'wine', 'cocktails', 'soft_drink')`
- [x] **USER ACTION:** Run `docs/schema.sql` (tables, triggers, RLS policies) in the new Supabase SQL Editor
- [x] **USER ACTION:** Create public Supabase Storage bucket named `releases` for OTA APK updates
- [x] Rename local SQLite file in `lib/core/database/app_database.dart` from `mautamu.sqlite` to `galaxythuo.sqlite`
- [x] Create idempotent 72-item SQL seed script (`docs/seed_inventory.sql`) from `Thuo Galaxy Ltd - Price List _ Inventory.xlsx`
- [x] Configure GitHub Repository Secrets for `.github/workflows/build-and-release.yml`:
  - `SUPABASE_URL`
  - `SUPABASE_ANON_KEY`
  - `SUPABASE_SERVICE_ROLE_KEY`
  - `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` (new release keystore)
  - Optional: `SENTRY_DSN`, `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT`

---

## 2. App Identity & Branding (`GalaxyThuo`)
- [x] Update `pubspec.yaml`: `name: galaxythuo`, description, and reset `version: 1.0.0+1` (plus `package:galaxythuo/` imports across `lib/` and `test/`)
- [x] Update `android/app/build.gradle.kts`: `namespace` and `applicationId` to `com.galaxythuo.pos`
- [x] Update `android/app/src/main/kotlin/com/galaxythuo/pos/MainActivity.kt` and `app_package_info.dart` channel (`com.galaxythuo.app/package_info`)
- [x] Update `android/app/src/main/AndroidManifest.xml`: `android:label="GalaxyThuo"`
- [x] Replace launcher icons in `android/app/src/main/res/mipmap-*/ic_launcher*.png`
- [x] Replace native splash images (`android/app/src/main/res/drawable*/launch_image.png` and `assets/images/splash_portrait.png` / `splash_landscape.png`)
- [x] Update `splash_background` in `android/app/src/main/res/values/colors.xml` (`#1C1917`)
- [x] Update `lib/app.dart` (`GalaxyThuoApp`, `title: 'GalaxyThuo POS'`) and `lib/features/splash/presentation/splash_screen.dart`
- [x] Update `lib/main.dart`, `lib/core/services/crash_logger_service.dart`, `lib/core/widgets/global_error_boundary.dart`, `lib/core/widgets/app_update_dialog.dart`
- [x] Update receipt headers & share templates in `lib/core/services/receipt_printer_service.dart` and `lib/features/orders/presentation/widgets/order_receipt_dialog.dart`
- [x] Update CSV/PDF report headers & filenames in `lib/features/reports/data/services/reports_export_service.dart`

---

## 3. Theme & Vibe (Light + Dark Mode)
- [x] Update `lib/core/theme/app_colors.dart` from Sweet Pink to Warm Amber & Charcoal palette (with subtle zinc-charcoal dark-mode tokens & `AppThemeColors` helpers)
- [x] Add `AppTheme.dark` alongside `AppTheme.light` in `lib/core/theme/app_theme.dart`
- [x] Create `lib/features/settings/data/providers/theme_provider.dart` and wire `themeMode` in `lib/app.dart`
- [x] Add Appearance (Auto / Light / Dark) selector in `lib/features/settings/presentation/settings_screen.dart`
- [x] Update category card colors & emojis for `[food, beer, spirits, wine, cocktails, soft_drink]`
- [x] Add Grid / Excel-style List View toggle (`ProductListTable`) and tap-anywhere add-to-cart on Sell screen
- [x] Add M-Pesa Daraja STK Push (`MpesaService` + Supabase Edge Functions `mpesa-stk-push`, `mpesa-stk-query`, `mpesa-callback`)
- [ ] **USER ACTION:** Deploy M-Pesa Edge Functions and set production Daraja `MPESA_*` secrets in Supabase

---

## 4. Centralize Categories & Copy
- [x] Create `lib/core/constants/app_categories.dart` as the single source of truth for `[food, beer, spirits, wine, cocktails, soft_drink]`
- [x] Create `lib/core/constants/app_brand.dart` for shared brand strings (`GalaxyThuo`, receipt defaults, etc.)
- [x] Refactor category references to use `app_categories.dart`:
  - [x] `lib/core/theme/app_colors.dart`
  - [x] `lib/core/database/tables/products_table.dart`
  - [x] `lib/features/sell/data/providers/products_provider.dart` & `category_filter_row.dart`
  - [x] `lib/features/products/presentation/add_edit_product_screen.dart`
  - [x] `lib/features/reports/data/providers/reports_provider.dart`
  - [x] `lib/features/reports/presentation/widgets/sales_by_category_chart.dart`
  - [x] `lib/features/reports/presentation/widgets/top_products_list.dart`
- [x] Replace remaining candy/Mautamu copy in UI screens, tutorial, release notes, and auth dialogs

---

## 5. Bar & Restaurant Logic (Using Existing `orders.status` & `customer_name`)
- [x] **Open Tabs / Table Bills (`status = 'pending'`):**
  - [x] Add "Open Tab / Save Bill" option in `checkout_screen.dart` & `cart_provider.dart` using `customerName` for table/guest name (deducts stock immediately)
  - [x] Add "Open Tabs" tab in `orders_screen.dart`
  - [x] Support adding more items to an existing open tab and settling (`pending` → `paid` + payment method + receipt)
- [x] **Owner-PIN Order Voiding (`status = 'voided'`):**
  - [x] Add "Void Order" button in `order_detail_sheet.dart` gated by Owner PIN (`PinService` / `PinPadView`)
  - [x] Implement atomic void in `OrderDao`: set `status = 'voided'`, `syncedAt = null`, and restore `products.stockQuantity`
- [x] **Shift & Revenue Reporting:**
  - [x] Exclude `voided` and `pending` orders from paid revenue, payment totals, and top products in `reports_provider.dart` and `orders_screen.dart`
  - [x] Display Open Tabs total and Voided count separately
  - [x] Add per-cashier shift summary using `orders.cashierName`

---

## 6. Tests & `v1.0.0` Release
- [x] Update existing tests & fixtures for `GalaxyThuo` and the 6 bar/restaurant categories
- [x] Update `.github/workflows/build-and-release.yml` (`GalaxyThuo POS`, `galaxythuo-pos.apk`, artifact names, release title/notes)
- [ ] Run `flutter pub get && flutter analyze && flutter test` locally before demo
- [ ] **USER ACTION:** Tag `v1.0.0` and push when ready for production release APK build + Supabase OTA upload




