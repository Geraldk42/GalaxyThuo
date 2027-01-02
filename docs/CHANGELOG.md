# DukaFlow POS — Changelog & Release Notes

## [v1.0.11] - DukaFlow SaaS, Dynamic Brand Theme, Warehouse Dispatch & Printable Audits
- 🚀 **Rebranded to DukaFlow POS (SaaS)**: Dynamic Business Name & Brand Color Theme (`store_profiles`) synced to the Store Owner's Supabase account so logging in on any device automatically applies their brand identity across all screens.
- 🎨 **2-Step Store Owner Onboarding Wizard**: Configure Business Name, Brand Color Theme, Warehouse-only Main Store, and Retail Shops in seconds.
- 🏭 **Warehouse-Only Main Store & 2-Step Dispatch / Receive**: Main Store holds bulk stock and dispatches to retail shops (`dispatched` → `received`) with `dispatched_by` / `received_by` actor timestamps, while Owner Stock Consumption works across both Shops and Warehouses.
- 🖨️ **Printable Audit Trails & Vouchers (`AuditPrinterService`)**: Print **80mm Thermal Vouchers**, **A4 PDF Audit Reports**, or share PDFs for Stock Requests, Dispatches, Receipts, and Owner Stock Consumptions with full actor attribution and signature lines.
- 📦 **Batch Multi-Item Transfers & Requests**: Queue multiple products per stock request or dispatch.

## [v1.0.10] - Multi-Shop Paper Trail, Partial Transfers, Staff Editing & Owner Consumption
- 🏪 **Multi-Shop Management & Order Attribution**: Store Owners can create and name multiple shops (`shops` & `shop_inventory`), inspect stock across every branch, and see which shop every order belongs to (`orders.shop_id` / `orders.shop_name`) with cross-shop filtering.
- 🔄 **Inter-Shop Stock Transfers & Partial Fulfillment (`stock_transfers`)**: Cashiers can request stock from another shop for manager approval, and Store Owners can edit/partially fulfill requests (logged in the transfer audit trail) or transfer stock directly between any shops.
- 👥 **Strict Cashier Shop Assignment & Staff Editing**: Cashiers are restricted to logging in to their single assigned shop; Store Owners can edit staff details (name, role, assigned shop) and toggle PIN visibility when setting or resetting PINs.
- 🏷️ **Custom Product Categories**: Store Owners can create new product categories (`product_categories`) with custom names and emoji icons directly when adding or editing products in the catalog.
- 🔒 **Owner Stock Consumption & Biometric Audit Trail**: Added **Owner Stock Consumption** (`stock_consumptions`) in Settings allowing Store Owners to deduct consumed stock from any shop's catalog, authorized via device Biometrics (`local_auth` with Store Owner PIN fallback) and logged in an immutable audit trail.

## [v1.0.9] - Open Tabs, M-Pesa Tab Settlement & Cross-Device Staff Sync
- 📱 **M-Pesa STK Push on Tab Settlement**: Prompt customers for their M-Pesa PIN or confirm manual Till/Paybill payments when settling open tabs.
- 👥 **Cross-Device Staff Sync**: Cashiers & Store Owners created on one device sync securely across all devices under the same Store Owner account (`staff_members`).
- 🧾 **Dedicated Open Tabs Screen & Order Voiding**: Open, append items to, print unpaid bills for, and settle customer tabs; void orders with Store Owner PIN verification and automatic stock restoration.

## [v1.0.3] - M-Pesa Daraja STK Push & Subtle Dark Mode
- 💳 **M-Pesa Daraja STK Push**: Added `MpesaService` and 3 Supabase Edge Functions (`mpesa-stk-push`, `mpesa-stk-query`, `mpesa-callback`) supporting both Paybill (`CustomerPayBillOnline`) and Till (`CustomerBuyGoodsOnline`) with live status polling and manual M-Pesa fallback.
- 🌙 **Subtle Dark Mode Polish**: Refined the dark palette to soft zinc-charcoal (`#18181B` canvas, `#222226` cards, `#2A2A2F` inputs, `#E4E4E7` ink) and unified theme-aware styling across all screens, dialogs, and text inputs.
- 👁️ **Cloud Auth UX**: Added a show/hide password toggle and theme-aware input styling in the Link Cloud Account modal.

## [v1.0.2] - Excel-Style Catalog View, Tap-to-Add & Inventory Seed
- 📋 **Grid / List View Toggle**: Added a persistent Grid / Excel-style List (`ProductListTable`) toggle on the Sell screen.
- 👆 **Tap-Anywhere Add to Cart**: Tapping anywhere on a product card or table row immediately adds the item to the cart with haptic feedback and live `Nx` badges.
- 🗄️ **Inventory Seed Script**: Added `docs/seed_inventory.sql` seeding all 72 items from `Thuo Galaxy Ltd - Price List _ Inventory.xlsx`.
- 🐧 **Linux Build Fix**: Added `-Wno-deprecated-literal-operator` in `linux/CMakeLists.txt` for newer Clang toolchains.

## [v1.0.1] - Offline Login Resilience & Supabase-Only OTA
- 🛡️ **Offline Auth Error Handling**: Added offline pre-flight checks and `NetworkExceptionClassifier` handling in `SupabaseAuthDialog` so network drops show calm messages instead of raw backend exceptions.
- 🚀 **Lean OTA Pipeline**: Removed GitHub Artifact upload steps from `.github/workflows/build-and-release.yml` so releases publish directly to Supabase Storage (`releases/galaxythuo-pos.apk`) and `app_versions`.

## [v1.0.0] - GalaxyThuo Bar & Restaurant Adaptation
- 🥂 **Brand & Schema Adaptation**: Rebranded from Mautamu POS to **GalaxyThuo POS** (`com.galaxythuo.pos`, `galaxythuo.sqlite`), with centralized bar & restaurant categories (`food`, `beer`, `spirits`, `wine`, `cocktails`, `soft_drink`) in `AppCategories` and `AppBrand`.
- 🎨 **Warm Amber & Charcoal Theme**: Replaced Sweet Pink with Warm Amber (`#D97706`) and added full Light / Dark / System theme switching in Settings.
- 🖼️ **Custom Visual Assets**: Generated and installed GalaxyThuo app icons and portrait/landscape splash screens.

---

### Legacy Mautamu POS History (Pre-Fork)

## [v1.1.1] - Feature & Stability Release
- 📊 **Profit & Margins Calculator**: Added dynamic profit and expense tracking for Day, Week, and Month reporting windows, with itemized and lump-sum expense entry, real-time Net Profit / Margin %, and date-stamped CSV & PDF exports.
- 🔒 **User Data Isolation & Offline Air-Gap**: Guaranteed complete air-gap for unlinked offline accounts (0 network sync requests) and strict `user_id` query scoping for cloud-linked accounts, preventing cross-tenant data exposure or overwrites.
- ⚡ **Instant Native Launch (Zero Double Splash)**: Removed redundant secondary Flutter splash screen; app launches immediately from native OS boot into the POS Sell screen.
- ✨ **Sell Screen Interface Polish**: Eliminated ghost bottomSheet container above navigation bar, providing a clean floating cart pill experience.
- 🛠️ **Unified App Versioning**: Decoupled `CrashLoggerService` from static version strings so telemetry dynamically resolves versioning from runtime platform metadata without manual edits.

## [v1.1.0] - Milestone Release
- 🎨 **UI/UX Design System Overhaul**: Refined typography, unified Apple Inset-Grouped cards with 1px hairlines, and floating Apple Pay-style cart bar (`#1D1D1F`).
- 🍬 **Brand Visual Identity**: Custom confectionery 3D ribbon app icon across Android (all mipmap densities + roundIcon), iOS, and Web.
- ⚡ **Instant Native Cold-Start Splash**: Zero-delay launch screen via Android `launch_background.xml` and orientation-aware launch screen with tap-to-skip.
- 📱 **Dynamic Viewport Responsiveness**: Full-width Product Management search bar and category filter rows that gracefully accommodate 6.7" displays without clipping.
- 📊 **Executive Analytics & KPI Dashboard**: Hero revenue card in signature Sweet Pink (`#FF1493`), tabular numerals, ranked top-sellers, and proportional payment distribution.
- 📳 **Targeted Physical Haptics**: Added Android `VIBRATE` permission, strictly constrained to barcode scans, PIN entry, and sale completion.
- 🛡️ **Inventory & Concurrency Hardening**: Enforced `maxStock` limits, pre-sale SQLite live stock verification, and IEEE 754 financial precision rounding.
- 🎓 **Staff Onboarding & Tutorials**: 4-step cashier onboarding guide and streamlined release notes update presentation.

## [v1.0.14]
- 🛡️ **Permanent Catalog Deletion & Anti-Resurrection Tombstones**: Implemented secure storage deletion tombstones and immediate Supabase remote deletion (`SyncEngine.deleteProduct`), preventing `pullProducts()` from resurrecting locally deleted products.
- 📦 **Resilient Cloud Barcode Synchronization**: Isolated payload retries when remote schemas lack `user_id` so that `barcode` and `stock_quantity` remain intact, and automatically mark existing products with barcodes for sync.
- 🎓 **Dedicated Cashier Mini-Tutorial**: Introduced a focused 4-step onboarding guide (Sell, Barcode Scanner & Cart, Tender & Change, Receipts & Orders) shown on first login for cashiers.
- 🚀 **Silent App Updates**: Decoupled tutorials from app updates; updating the app now directly presents the What's New release notes dialog without repeating tutorial walkthroughs.

## [v1.0.13]
- 🛡️ **Delete Confirmation Null-Check Fix (Sentry 146255827)**: Resolved crash caused by popping unmounted product item contexts during deletion by using dedicated dialog contexts and dismissing the dialog before deleting.
- 📦 **Cloud Barcode Synchronization**: Enabled bidirectional sync of product barcodes to Supabase (`pushUnsyncedProducts` and `pullProducts`) with graceful fallback for legacy database schemas.
- ⚡ **Restock Flow Optimization**: Popped restock dialogs immediately before triggering inventory updates to eliminate UI unmount race conditions.

## [v1.0.12]
- 📷 **Barcode Scanner R8 / ProGuard Fix**: Added ProGuard keep rules for Google ML Kit Barcode Scanning, Barhopper, and CameraX, resolving runtime `getClass()` NullPointerException on Android release builds.
- 📊 **Tiered Error Telemetry System**: Classified all error telemetry into standard severity tiers (`fatal`, `error`, `warning`, `info`) and origin categories (`code`, `device`, `permission`, `network`, `auth`).
- 🔄 **Over-The-Air (OTA) Update Resilience**: Normalized Android split-per-ABI version codes so updates trigger seamlessly across all physical device architectures (`arm64-v8a`, `armeabi-v7a`).
- 🛡️ **Dual-Engine Telemetry & Schema Fallback**: Telemetry dispatches to both Supabase `app_crashes` and Sentry with automatic column schema fallback and contextual device metadata.
- 🖨️ **Graceful Hardware Degradation**: Non-blocking warning telemetry for camera permission denials, network interruptions during sync, and thermal printer disconnections.

## [v1.0.11]
- 🔐 **Multi-Tenant Store Isolation**: Scoped cloud product catalogs and order history by authenticated store owner account (`user_id`), preventing data cross-exposure between stores.
- 📷 **Barcode Camera Scanner Reliability**: Added explicit camera permissions to AndroidManifest, interactive "Start / Retry Camera" action button in error view, and automatic lifecycle resume after granting permissions.
- 🛡️ **Resilient Supabase Crash Logging**: Aligned POS crash audit payloads with `public.app_crashes` schema so unhandled errors are safely recorded directly to Supabase.
- 🧹 **Clean Initial State**: Removed automatic seeding of sample products on fresh install and database wipe for clean store operation.
- 🔑 **Dynamic Security Tag Hiding**: Automatically hide "Default PIN" hints across the PIN pad and operator switch dialogs once custom PINs are configured.
- 📅 **Custom Date Range Reporting**: Select any specific calendar date to analyze daily revenues, payment splits, and itemized sales, with date-stamped CSV & PDF exports.
- 🎨 **Un-Cramped POS Analytics Layout**: Generous card heights, scalable KPI values, and responsive payment legends to prevent text clipping across mobile screens.
- 📶 **Non-Intrusive Offline Banner**: Relocated offline status indicator into structural layout so it never obstructs AppBar action buttons or status controls.
- ⚡ **Build Number Display Normalization**: Normalized ABI-offset version codes (e.g. 2011) to display the clean build number in Settings.
- 💡 **Comprehensive 7-Step Feature Tour**: Completely overhauled interactive onboarding walkthrough covering barcode scanning, thermal printing, WhatsApp digital receipts, specific date analytics, staff roles, offline sync, and VAT configuration, automatically launched following app updates.

## [v1.0.10]
- 🖨️ **Receipt Printing & WhatsApp Sharing**: Print receipts directly to thermal printers via Android PrintManager, or share receipts as formatted text and PDF on WhatsApp or SMS.
- 📊 **Reports CSV & PDF Export**: Export accounting data to CSV (for Excel) or a printable PDF sales summary.
- 🔍 **Barcode Scanner**: Added quick camera barcode scanner to the Sell screen to scan product barcodes and add items instantly to the cart.
- ⚙️ **Custom Tax Rate & Payment Toggles**: Change tax percentage from 16% to custom in Settings, and enable/disable Cash, M-Pesa, or Card payment methods.
- 💡 **Interactive App Tutorial**: 4-step walkthrough for new users and cashiers with full replay support.
- 🛡️ **Owner Security Alert**: Automatic alert advising owners to change the default master PIN (1234) on first launch.
- 🗑️ **Data Reset / Danger Zone**: Safely clear offline cache and database with PIN authentication.
- 🩹 **Stability & Telemetry Fixes**: Hardened cloud order push against schema cache mismatches (PGRST204), eliminated null-assertion crashes across reports and UI, and enabled automatic Sentry debug symbol uploads in CI.

## [v1.0.9]
- 🔄 **Cloud Order Recovery**: Automatically pull past orders, line items, and product catalog upon signing in with an owner account.
- 🛡️ **In-App Sentry Telemetry**: Live Sentry connection status and "Verify Ping" test button in Settings.
- 📦 **OTA Native FileProvider**: Fixed in-app update crashes on Android 10+ with hardened FileProvider and InstallResultReceiver.

## [v1.0.8]
- ☁️ **Supabase Cloud Bucket Storage**: Fast, persistent in-app OTA APK downloads from public storage bucket.
- 🔑 **Unified Keystore Signing**: Consistent SHA-256 release certificate across local and CI/CD builds.
