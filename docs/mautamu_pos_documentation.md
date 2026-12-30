# 🍬 Mautamu POS — Complete Build Documentation

> **Mautamu** — A cross-platform Point of Sale app for a sweet shop (candy, ice cream, cakes, and soft drinks). Built with Flutter for Android, iOS, and Web. Offline-first, fast, and delightfully pink.

---

## Table of Contents

1. [App Overview](#1-app-overview)
2. [Tech Stack Decision](#2-tech-stack-decision)
3. [UI Design System](#3-ui-design-system)
4. [Screen Designs (Mockups)](#4-screen-designs)
5. [Architecture](#5-architecture)
6. [Database Schema](#6-database-schema)
7. [Offline-First Strategy](#7-offline-first-strategy)
8. [Project Structure](#8-project-structure)
9. [Core Dependencies](#9-core-dependencies)
10. [Implementation Roadmap](#10-implementation-roadmap)
11. [Error Handling Strategy](#11-error-handling-strategy)
12. [Animation Guidelines](#12-animation-guidelines)
13. [Performance Guidelines](#13-performance-guidelines)

---

## 1. App Overview

| Property | Detail |
|---|---|
| **App Name** | Mautamu POS |
| **Target Platforms** | Android (primary), iOS, Web (optional) |
| **Framework** | Flutter (Dart) |
| **Primary Users** | Shop cashiers / owners |
| **Core Function** | Ring up sales, track orders, view daily reports |
| **Network Model** | Offline-first — works 100% offline, syncs when online |

### Key Screens

| Screen | Purpose |
|---|---|
| **Sell** (Home) | Browse products by category, add to cart |
| **Cart / Checkout** | Review order, select payment, complete sale |
| **Orders** | View transaction history (today / all time) |
| **Reports** | Daily/weekly sales summary, best sellers |
| **Products** | Manage product catalog (owner mode) |
| **Settings** | Tax rate, business info, sync settings |

---

## 2. Tech Stack Decision

### ✅ Recommended Stack (over pure PostgreSQL)

| Layer | Choice | Why |
|---|---|---|
| **Frontend** | Flutter 3.x | Cross-platform, single codebase, fast 60fps rendering |
| **Local DB** | **Drift (SQLite)** | Type-safe, auto-generated DAOs, reactive streams |
| **Remote DB** | **Supabase (PostgreSQL)** | Realtime, Auth, REST/GraphQL, generous free tier |
| **Sync Layer** | Custom sync engine via Supabase Realtime + REST | Full control over conflict resolution |
| **State Mgmt** | **Riverpod** | Compile-safe, testable, works great offline |
| **Navigation** | **GoRouter** | Deep linking, web-compatible |
| **Local Auth** | flutter_secure_storage | PIN lock for owner mode |

### Why Drift over Hive/Isar?
- **Drift** is the fastest for relational data (joins between orders ↔ products)
- Auto-generates type-safe query builders
- Built-in reactive streams (UI updates automatically when DB changes)
- Excellent migration support as schema evolves

### Why Supabase over plain PostgreSQL?
- Supabase wraps PostgreSQL with a REST API, Realtime websockets, and Auth
- No need to host/maintain a PostgreSQL server
- Built-in Row Level Security for multi-tenant safety
- The free tier handles ~50K active users/month — more than enough for a single shop

---

## 3. UI Design System

### 3.1 Color Palette

```dart
// lib/core/theme/app_colors.dart

class AppColors {
  // Primary
  static const Color hotPink       = Color(0xFFFF1493);  // primary CTA
  static const Color lightPink     = Color(0xFFFF69B4);  // secondary accents
  static const Color deepRose      = Color(0xFFE91E8C);  // pressed states

  // Backgrounds
  static const Color background    = Color(0xFFFFF5F8);  // main background
  static const Color cardWhite     = Color(0xFFFFFFFF);  // card surfaces
  static const Color blushCard     = Color(0xFFFFF0F5);  // product card bg

  // Complementary
  static const Color coral         = Color(0xFFFF6B6B);  // warm accent
  static const Color peach         = Color(0xFFFFB347);  // warning / pending
  static const Color mint          = Color(0xFF4ECDC4);  // success / paid

  // Text
  static const Color textDark      = Color(0xFF1A1A2E);  // headings
  static const Color textMedium    = Color(0xFF4A4A68);  // body
  static const Color textLight     = Color(0xFF9E9EBA);  // hints / subtitles

  // Status
  static const Color success       = Color(0xFF27AE60);
  static const Color warning       = Color(0xFFF39C12);
  static const Color error         = Color(0xFFE74C3C);
  static const Color offline       = Color(0xFF95A5A6);
}
```

### 3.2 Typography

```dart
// lib/core/theme/app_text_styles.dart
// Use Google Fonts: "Poppins" for headings, "Inter" for body text

TextTheme mautamuTextTheme = TextTheme(
  displayLarge:  GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.w700),
  headlineMedium: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600),
  titleMedium:   GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
  bodyLarge:     GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w400),
  bodyMedium:    GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400),
  labelLarge:    GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
);
```

### 3.3 Component Specs

| Component | Spec |
|---|---|
| Border radius (cards) | `16px` |
| Border radius (buttons) | `12px` |
| Border radius (chips/pills) | `50px` (fully rounded) |
| Primary button height | `56px` |
| Card elevation | `2dp` with pink shadow `Color(0x1AFF1493)` |
| Icon size (nav) | `24px` |
| Grid columns (products) | `2` on phone, `3-4` on tablet |
| Category pill padding | `12px horizontal, 8px vertical` |

---

## 4. Screen Designs

### 4.1 Home / Sell Screen
![Dashboard Mockup](/home/gerald/.gemini/antigravity-ide/brain/878fa41d-f090-46d7-b964-b6040b5d7d82/pos_dashboard_mockup.jpg)

**Elements:**
- `AppBar`: Logo + Search field + Cart icon (badge with item count)
- `CategoryFilterRow`: Horizontally scrollable pill buttons — All, Candy, Ice Cream, Cakes, Soft Drinks
- `ProductGrid`: 2-column `GridView.builder` with `ProductCard` widgets
- `ProductCard`: Image (top), name, price, `+` FAB button (hot pink)
- `FloatingCartBar`: Slides up from bottom when cart has items — shows count + total
- Offline indicator banner (amber, slides down when offline)

### 4.2 Cart / Checkout Screen
![Checkout Mockup](/home/gerald/.gemini/antigravity-ide/brain/878fa41d-f090-46d7-b964-b6040b5d7d82/pos_cart_checkout_mockup.jpg)

**Elements:**
- `OrderItemList`: Each row — thumbnail, name, quantity stepper `[−][n][+]`, line total
- Swipe-to-delete on each item
- Order totals: Subtotal → Tax → **Total** (hot pink, large)
- `PaymentMethodSelector`: Cash / M-Pesa / Card — tappable cards with border on selection
- Optional customer name field
- `CompleteSaleButton`: Full-width hot pink gradient with receipt icon

### 4.3 Orders Screen
![Orders & Reports Mockup](/home/gerald/.gemini/antigravity-ide/brain/878fa41d-f090-46d7-b964-b6040b5d7d82/pos_orders_report_mockup.jpg)

**Elements:**
- Tab bar: "Today" | "All Time"
- `OrderCard`: Order #, item count, total, timestamp, status badge (PAID/PENDING)
- Hot pink left-border accent on each card
- Tap to expand and see line items
- Pull-to-refresh triggers manual sync

### 4.4 Reports Screen

**Elements:**
- Date range picker (Today / This Week / This Month / Custom)
- Summary stats: Total Revenue, Total Orders, Average Order Value
- `SalesByCategoryChart`: Horizontal bar chart (fl_chart)
- `TopProductsList`: Top 5 best sellers
- Export button (PDF or CSV) — future phase

### 4.5 Products Screen (Owner Mode)

**Elements:**
- Same grid as Sell screen but with edit/delete overlays
- `FloatingActionButton` — Add new product
- Product form: Name, Category, Price, Image (camera/gallery), Stock quantity (optional)
- PIN protection to access this screen

### 4.6 Settings Screen

**Elements:**
- Business Name, Logo
- Tax Rate (%) — editable
- Payment methods toggle (enable/disable Cash, M-Pesa, Card)
- Sync settings (manual / auto every X minutes)
- Supabase connection status
- Clear local data (danger zone, PIN required)
- App version info

---

## 5. Architecture

### Pattern: **Feature-first Clean Architecture**

```
lib/
├── core/
│   ├── theme/          # Colors, text styles, theme data
│   ├── database/       # Drift DB definition and DAOs
│   ├── sync/           # Sync engine (offline → Supabase)
│   ├── network/        # Supabase client wrapper
│   └── utils/          # Formatters, validators, extensions
│
├── features/
│   ├── sell/           # Home screen + cart logic
│   │   ├── data/       # ProductRepository, CartRepository
│   │   ├── domain/     # Product model, CartItem model
│   │   └── presentation/ # Screens, widgets, providers
│   │
│   ├── orders/         # Order history
│   ├── reports/        # Analytics & summary
│   ├── products/       # Product catalog management
│   └── settings/       # App settings
│
└── main.dart
```

### State Management with Riverpod

```dart
// Example: Cart provider
@riverpod
class CartNotifier extends _$CartNotifier {
  @override
  List<CartItem> build() => [];

  void addItem(Product product) {
    // Check if already in cart, increment qty
    state = [...state]; // immutable update
  }

  void removeItem(String productId) { ... }
  void clearCart() { state = []; }

  double get subtotal => state.fold(0, (sum, item) => sum + item.lineTotal);
}
```

---

## 6. Database Schema

### 6.1 Local SQLite Schema (Drift)

```sql
-- products table
CREATE TABLE products (
  id           TEXT PRIMARY KEY,
  name         TEXT NOT NULL,
  category     TEXT NOT NULL,  -- 'candy'|'ice_cream'|'cake'|'soft_drink'
  price        REAL NOT NULL,
  image_url    TEXT,
  image_local  TEXT,           -- local file path for offline
  is_active    INTEGER DEFAULT 1,
  created_at   TEXT NOT NULL,
  updated_at   TEXT NOT NULL,
  synced_at    TEXT            -- null = pending sync
);

-- orders table
CREATE TABLE orders (
  id           TEXT PRIMARY KEY,
  order_number TEXT NOT NULL,
  customer_name TEXT,
  subtotal     REAL NOT NULL,
  tax_amount   REAL NOT NULL,
  total        REAL NOT NULL,
  payment_method TEXT NOT NULL,
  status       TEXT DEFAULT 'paid', -- 'paid'|'pending'|'voided'
  created_at   TEXT NOT NULL,
  synced_at    TEXT
);

-- order_items table
CREATE TABLE order_items (
  id           TEXT PRIMARY KEY,
  order_id     TEXT NOT NULL REFERENCES orders(id),
  product_id   TEXT NOT NULL,
  product_name TEXT NOT NULL,  -- denormalized for history integrity
  unit_price   REAL NOT NULL,
  quantity     INTEGER NOT NULL,
  line_total   REAL NOT NULL
);

-- settings table (key-value)
CREATE TABLE app_settings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
```

### 6.2 Supabase (Remote PostgreSQL) Schema

Mirrors the local schema with additions:
- `user_id` ownership columns on products and orders for cross-device store sync
- `shop_id` for multi-shop (future)
- Row Level Security policies enabled
- `updated_at` index for incremental sync queries

For existing Supabase projects, apply
[`20261209120000_add_store_user_id.sql`](../supabase/migrations/20261209120000_add_store_user_id.sql)
and backfill existing products and orders with the store owner's Auth user UUID.

```sql
-- Supabase: enable RLS on all tables
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders   ENABLE ROW LEVEL SECURITY;

-- Sync query pattern: fetch everything updated since last sync
SELECT * FROM orders WHERE updated_at > '2024-01-01T00:00:00Z';
```

---

## 7. Offline-First Strategy

### How It Works

```
┌─────────────┐     writes/reads     ┌──────────────────┐
│  Flutter UI  │ ◄─────────────────► │  Drift (SQLite)  │  ← ALWAYS the source of truth
└─────────────┘                      └────────┬─────────┘
                                              │ sync when online
                                     ┌────────▼─────────┐
                                     │    Supabase      │  ← Remote backup/multi-device
                                     │  (PostgreSQL)    │
                                     └──────────────────┘
```

### Sync Rules

| Scenario | Behavior |
|---|---|
| **No internet** | App works fully. Writes go to local DB with `synced_at = null` |
| **Internet restored** | Sync engine wakes up, pushes unsynced records |
| **Background sync** | Runs every 5 minutes via `WorkManager` (Android) |
| **Manual refresh** | Pull-to-refresh on Orders screen or Settings |
| **Conflict** | Local wins for orders (immutable once created). Server wins for products. |
| **Sync status** | Bottom status bar shows "● Synced" / "● Syncing…" / "● Offline" |

### Sync Engine Flow

```dart
class SyncEngine {
  Future<void> sync() async {
    if (!await _hasInternet()) return;

    // 1. Push local unsynced orders to Supabase
    final unsyncedOrders = await _db.getUnsyncedOrders();
    for (final order in unsyncedOrders) {
      await _supabase.from('orders').upsert(order.toJson());
      await _db.markOrderSynced(order.id);
    }

    // 2. Pull product updates from Supabase (server wins)
    final lastSync = await _settings.getLastProductSync();
    final updates = await _supabase
        .from('products')
        .select()
        .gt('updated_at', lastSync);
    await _db.upsertProducts(updates);
    await _settings.setLastProductSync(DateTime.now());
  }
}
```

---

## 8. Project Structure

```
mautamu/
├── android/
├── ios/
├── lib/
│   ├── main.dart                    # App entry, Riverpod scope
│   ├── app.dart                     # MaterialApp, GoRouter, ThemeData
│   │
│   ├── core/
│   │   ├── theme/
│   │   │   ├── app_colors.dart
│   │   │   ├── app_text_styles.dart
│   │   │   └── app_theme.dart
│   │   ├── database/
│   │   │   ├── app_database.dart    # Drift DB class
│   │   │   ├── daos/
│   │   │   │   ├── product_dao.dart
│   │   │   │   └── order_dao.dart
│   │   │   └── tables/
│   │   │       ├── products_table.dart
│   │   │       ├── orders_table.dart
│   │   │       └── order_items_table.dart
│   │   ├── sync/
│   │   │   ├── sync_engine.dart
│   │   │   └── sync_status_provider.dart
│   │   ├── network/
│   │   │   └── supabase_client.dart
│   │   └── utils/
│   │       ├── currency_formatter.dart
│   │       ├── date_formatter.dart
│   │       └── uuid_generator.dart
│   │
│   ├── features/
│   │   ├── sell/
│   │   │   ├── domain/
│   │   │   │   ├── product.dart
│   │   │   │   └── cart_item.dart
│   │   │   ├── data/
│   │   │   │   ├── product_repository.dart
│   │   │   │   └── cart_repository.dart
│   │   │   └── presentation/
│   │   │       ├── sell_screen.dart
│   │   │       ├── providers/
│   │   │       │   ├── products_provider.dart
│   │   │       │   └── cart_provider.dart
│   │   │       └── widgets/
│   │   │           ├── product_card.dart
│   │   │           ├── category_filter_row.dart
│   │   │           └── floating_cart_bar.dart
│   │   │
│   │   ├── checkout/
│   │   │   └── presentation/
│   │   │       ├── checkout_screen.dart
│   │   │       └── widgets/
│   │   │           ├── order_item_row.dart
│   │   │           ├── order_totals.dart
│   │   │           └── payment_method_selector.dart
│   │   │
│   │   ├── orders/
│   │   ├── reports/
│   │   ├── products/
│   │   └── settings/
│   │
│   └── shared/
│       └── widgets/
│           ├── app_button.dart
│           ├── status_badge.dart
│           ├── offline_banner.dart
│           └── sync_indicator.dart
│
├── test/
│   ├── unit/
│   └── widget/
│
└── pubspec.yaml
```

---

## 9. Core Dependencies

```yaml
# pubspec.yaml (key dependencies)
dependencies:
  flutter:
    sdk: flutter

  # State Management
  flutter_riverpod: ^2.5.1
  riverpod_annotation: ^2.3.5

  # Navigation
  go_router: ^13.2.0

  # Local Database (Offline-first)
  drift: ^2.18.0
  sqlite3_flutter_libs: ^0.5.20
  path_provider: ^2.1.3
  path: ^1.9.0

  # Remote Database
  supabase_flutter: ^2.3.4

  # UI & Fonts
  google_fonts: ^6.2.1
  fl_chart: ^0.68.0          # Charts for reports
  cached_network_image: ^3.3.1
  shimmer: ^3.0.0             # Loading skeleton effect

  # Background Sync
  workmanager: ^0.5.2

  # Utilities
  uuid: ^4.4.0
  connectivity_plus: ^6.0.3
  intl: ^0.19.0
  flutter_secure_storage: ^9.0.0

dev_dependencies:
  drift_dev: ^2.18.0
  build_runner: ^2.4.9
  riverpod_generator: ^2.4.0
  flutter_test:
    sdk: flutter
```

---

## 10. Implementation Roadmap

### 🚀 Phase 1 — Foundation (Week 1–2)
**Goal: App runs, shows products, can ring up a sale offline**

- [ ] Convert Android project to Flutter project (`flutter create --project-name mautamu .`)
- [ ] Setup theme (colors, fonts, ThemeData)
- [ ] Setup GoRouter navigation (5 tabs)
- [ ] Setup Drift database with all 3 tables + migrations
- [ ] Seed 10 sample products (5 per category)
- [ ] Build `SellScreen` — product grid + category filter
- [ ] Build `ProductCard` widget with add-to-cart animation
- [ ] Build cart state with Riverpod (`CartNotifier`)
- [ ] Build `FloatingCartBar` (slides up when items added)
- [ ] Build `CheckoutScreen` — items, totals, payment selector
- [ ] Implement "Complete Sale" — saves order to local DB
- [ ] Show success animation / receipt summary on sale complete

### 📋 Phase 2 — Orders & Reports (Week 3)
**Goal: Owner can see what was sold**

- [ ] Build `OrdersScreen` — list today's orders with status
- [ ] Pull-to-refresh on Orders screen
- [ ] Tap order to expand line items
- [ ] Build `ReportsScreen` — daily stats, category chart
- [ ] Implement date range filter (Today / Week / Month)
- [ ] Add `fl_chart` bar/pie chart for category breakdown

### ☁️ Phase 3 — Supabase Integration & Sync (Week 4)
**Goal: Data backs up to cloud, works multi-device**

- [ ] Setup Supabase project, create tables with RLS
- [ ] Build `SyncEngine` (push orders, pull products)
- [ ] Build `SyncStatusProvider` with Riverpod
- [ ] Show sync status indicator in UI (green dot / "Offline" badge)
- [ ] Implement background sync with WorkManager (every 5 min)
- [ ] Add Offline banner that slides in/out
- [ ] Handle sync errors gracefully with retry queue

### 🛍️ Phase 4 — Product Management (Week 5)
**Goal: Owner can manage catalog without developer help**

- [ ] Build `ProductsManagementScreen` with PIN lock
- [ ] Add/Edit/Deactivate products
- [ ] Image upload (camera or gallery → Supabase Storage)
- [ ] Category management
- [ ] Build `SettingsScreen` (tax rate, business name, payment methods)

### ✨ Phase 5 — Polish & Launch (Week 6)
**Goal: App is smooth, bug-free, ready for daily use**

- [ ] Add all micro-animations (see Animation Guidelines)
- [ ] Comprehensive error handling review
- [ ] Performance audit (image caching, lazy loading)
- [ ] Tablet layout optimization (3-column grid)
- [ ] PIN lock for owner screens
- [ ] End-to-end testing on physical Android device
- [ ] Generate signed APK for distribution

### 🔮 Phase 6 — Future Enhancements (Post-Launch)
- [ ] Receipt printing (Bluetooth thermal printer support)
- [ ] PDF/CSV export for reports
- [ ] Multi-user / staff login
- [ ] Barcode scanner support
- [ ] Customer loyalty tracking
- [ ] Low-stock alerts

---

## 11. Error Handling Strategy

### Principle: **Never crash, always explain**

#### Error Categories & Responses

| Scenario | UI Response |
|---|---|
| **No internet** | Amber offline banner at top: "Working offline — changes will sync when connected" |
| **Sale failed to save** | Red snackbar: "Sale not saved. Tap to retry." with retry action |
| **Sync failed** | Sync indicator turns red/orange: "Sync failed — will retry in 5 min" |
| **Product not found** | Inline empty state with helpful message + action |
| **Invalid price entry** | Field-level red underline with message: "Enter a valid price" |
| **Cart is empty** | Disable "Checkout" button, show tooltip on tap |
| **Database error** | Log error, show friendly "Something went wrong. Restart the app." |

#### Global Error Widget

```dart
// Wrap the app in an error boundary
class AppErrorWidget extends StatelessWidget {
  final Object error;
  const AppErrorWidget({required this.error, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.candy_exchange_rounded,
                size: 64, color: AppColors.hotPink),
            const SizedBox(height: 16),
            Text("Oops! Something went wrong.",
                style: Theme.of(context).textTheme.headlineMedium),
            ElevatedButton(
              onPressed: () => /* restart app */ null,
              child: const Text("Try Again"),
            ),
          ],
        ),
      ),
    );
  }
}
```

#### Retry Pattern for Sync

```dart
// Exponential backoff for sync retries
Future<void> syncWithRetry({int maxAttempts = 3}) async {
  for (int attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      await syncEngine.sync();
      return;
    } catch (e) {
      if (attempt == maxAttempts) rethrow;
      await Future.delayed(Duration(seconds: attempt * 2));
    }
  }
}
```

---

## 12. Animation Guidelines

### Principle: **Subtle, purposeful, fast (< 300ms)**

| Interaction | Animation |
|---|---|
| **Add item to cart** | Product card scales up briefly (`ScaleTransition`), cart icon badge bounces |
| **Category filter tap** | Active pill slides with `AnimatedContainer` color change (200ms) |
| **FloatingCartBar** | Slides in from bottom with `SlideTransition` (250ms) |
| **Checkout screen open** | Page slides in from right (default `GoRouter` transition) |
| **Sale complete** | Full-screen success overlay with confetti (`confetti` package) — 1.5s then auto-dismiss |
| **Loading products** | Shimmer skeleton cards (using `shimmer` package) |
| **Offline banner** | Slides down from top with `AnimatedContainer` height change (300ms) |
| **Swipe to delete cart item** | `Dismissible` widget with red background reveal |
| **Quantity stepper** | `AnimatedSwitcher` for count number change |
| **Sync indicator** | Spinning icon → checkmark when done (short rotation transition) |

```dart
// Example: Add to cart micro-animation
AnimatedScale(
  scale: _isAdding ? 0.92 : 1.0,
  duration: const Duration(milliseconds: 120),
  curve: Curves.easeInOut,
  child: AddToCartButton(onTap: _handleAdd),
)
```

---

## 13. Performance Guidelines

### Keep it Light & Fast

| Area | Guideline |
|---|---|
| **Product images** | Use `CachedNetworkImage` with placeholder shimmer. Store small thumbnails (max 400×400px) |
| **Product grid** | Always use `GridView.builder` (lazy) — never `GridView(children: [...])` |
| **Order list** | `ListView.builder` with `const` constructors on list items |
| **Database queries** | Use Drift streams (`watchAllProducts()`) — UI only rebuilds on actual changes |
| **Riverpod providers** | Scope providers to their feature — avoid global over-provision |
| **Build methods** | Extract widgets to `const` where possible |
| **Images** | Compress before upload (use `flutter_image_compress`) |
| **Sync** | Incremental sync using `updated_at` timestamps — never re-download everything |
| **App startup** | Initialize Drift DB and load products before showing UI (use `FutureProvider` with splash screen) |

### Target Metrics

| Metric | Target |
|---|---|
| App cold start to ready | < 2 seconds |
| Add-to-cart response | < 16ms (instant, 60fps) |
| Checkout screen load | < 100ms |
| Sync (50 orders) | < 3 seconds on 3G |
| APK size | < 30 MB |

---

## Quick Start: Converting to Flutter

```bash
# 1. Check Flutter installation
flutter doctor

# 2. In the Mautamu project directory, add Flutter
#    (Best approach: create Flutter project alongside Android project
#    OR use flutter create to add Flutter module)

# Option A: Create fresh Flutter project (recommended)
cd ~/AndroidStudioProjects
flutter create --org com.mautamu --project-name mautamu mautamu_flutter

# 3. Install dependencies
cd mautamu_flutter
flutter pub get

# 4. Generate Drift code
dart run build_runner build --delete-conflicting-outputs

# 5. Run on connected Android device
flutter run
```

---

*Documentation version 1.0 — Generated for Mautamu POS project, September 2026*
