# 🍬 Mautamu POS — Project Roadmap

> Track every milestone here. Check off tasks as they are completed.
> Last updated: September 2026

---

## 📊 Progress Overview

| Phase | Name | Status | ETA |
|---|---|---|---|
| 0 | Setup & Infrastructure | 🟡 In Progress | Week 1 |
| 1 | Foundation (Theme + DB + Sell Screen) | ⬜ Not Started | Week 1–2 |
| 2 | Orders & Reports | ⬜ Not Started | Week 3 |
| 3 | Supabase Sync | ⬜ Not Started | Week 4 |
| 4 | Product Management | ⬜ Not Started | Week 5 |
| 5 | Polish & Launch | ✅ Complete | Week 6 |
| 6 | Post-Launch Enhancements | 🟡 In Progress | TBD |

**Legend:** ✅ Done · 🟡 In Progress · ⬜ Not Started · ❌ Blocked

---

## Phase 0 — Setup & Infrastructure

### 0.1 Flutter Project
- [x] Install Flutter SDK (v3.44.6 ✅)
- [x] Run `flutter create --org com.mautamu --project-name mautamu .`
- [x] Move project to `/home/gerald/AndroidStudioProjects/mautamu/`
- [x] Confirm `flutter doctor` passes (Android toolchain ✅)
- [ ] Add all dependencies to `pubspec.yaml` and run `flutter pub get`
- [ ] Run `flutter run` on a device/emulator — confirm default app launches

### 0.2 Supabase Remote Database
- [ ] Create Supabase account at [supabase.com](https://supabase.com)
- [ ] Create new Supabase project (see full guide below)
- [ ] Create `products`, `orders`, `order_items`, `app_settings` tables
- [ ] Enable Row Level Security (RLS) on all tables
- [ ] Copy `SUPABASE_URL` and `SUPABASE_ANON_KEY` into Flutter app
- [ ] Test connection from app — confirm products can be fetched

### 0.3 Version Control
- [ ] Initialize git: `git init`
- [ ] Create `.env` file for secrets (add to `.gitignore`)
- [ ] Make first commit: "Initial Flutter project scaffold"
- [ ] (Optional) Push to GitHub/GitLab private repo

---

## Phase 1 — Foundation (Theme + Local DB + Sell Screen)

### 1.1 Theme & Design System
- [ ] Create `lib/core/theme/app_colors.dart` — full hot pink palette
- [ ] Create `lib/core/theme/app_text_styles.dart` — Poppins + Inter fonts
- [ ] Create `lib/core/theme/app_theme.dart` — `ThemeData` wired up
- [ ] Apply theme in `main.dart` — verify pink colors show on device

### 1.2 Navigation
- [ ] Add `go_router` to `pubspec.yaml`
- [ ] Create `lib/app.dart` with `GoRouter` — 5 routes
- [ ] Build bottom `NavigationBar` with 4 tabs: Home, Orders, Reports, Settings

### 1.3 Local Database (Drift / SQLite)
- [ ] Add `drift`, `drift_dev`, `sqlite3_flutter_libs`, `build_runner` to `pubspec.yaml`
- [ ] Create `lib/core/database/tables/` — define `Products`, `Orders`, `OrderItems` tables
- [ ] Create `lib/core/database/app_database.dart` — Drift DB class
- [ ] Run `dart run build_runner build` — generate `.g.dart` files
- [ ] Create `ProductDao` — CRUD + watch all products by category
- [ ] Create `OrderDao` — insert order + watch today's orders
- [ ] Seed 12 sample products (3 per category)

### 1.4 Sell Screen (Home)
- [ ] Build `SellScreen` — scaffold with AppBar + search + grid
- [ ] Build `CategoryFilterRow` — scrollable hot pink pills
- [ ] Build `ProductCard` widget — image, name, price, + button
- [ ] Wire category filter to product grid (Riverpod provider)
- [ ] Build `CartNotifier` provider (add/remove/clear items)
- [ ] Build `FloatingCartBar` — slides up when cart has items

### 1.5 Checkout Screen
- [ ] Build `CheckoutScreen` — order items list
- [ ] Build `OrderItemRow` — thumbnail, name, `[−][n][+]` stepper, price
- [ ] Implement swipe-to-delete on order items
- [ ] Build order totals section (subtotal, tax, total in hot pink)
- [ ] Build `PaymentMethodSelector` — Cash / M-Pesa / Card cards
- [ ] Optional customer name input field
- [ ] "Complete Sale" button → saves order to local Drift DB
- [ ] Success animation/overlay after sale → auto-dismiss after 2s

> **Phase 1 complete when:** A full sale can be rung up and saved locally with zero internet.

---

## Phase 2 — Orders & Reports

### 2.1 Orders Screen
- [x] Build `OrdersScreen` with tabs: "Today" | "All Time"
- [x] Build `OrderCard` — order #, count, total, timestamp, status badge
- [x] Tap order card → expand to show line items
- [x] Pull-to-refresh gesture
- [x] Empty state widget when no orders exist

### 2.2 Reports Screen
- [x] Add `fl_chart` to `pubspec.yaml`
- [x] Build `ReportsScreen` — date range selector
- [x] Summary stats cards: Total Revenue, Total Orders, Avg Order Value
- [x] `SalesByCategoryChart` — bar chart
- [x] `TopProductsList` — top 5 best-selling items

> **Phase 2 complete when:** Owner can see today's sales and category breakdown.

---

## Phase 3 — Supabase Sync (Cloud Backup)

### 3.1 Sync Engine
- [x] Add `supabase_flutter`, `connectivity_plus` to `pubspec.yaml`
- [x] Initialize Supabase client in `main.dart`
- [x] Create `lib/core/sync/sync_engine.dart`
  - Push unsynced orders to Supabase (by `synced_at IS NULL`)
  - Pull product updates from Supabase (incremental by `updated_at`)
  - Mark records as synced after successful push
- [x] Create `SyncStatusProvider` — exposes: `synced` / `syncing` / `offline` / `error`

### 3.2 Background Sync
- [ ] Add `workmanager` to `pubspec.yaml`
- [x] Register background task — sync on network reconnect and checkout
- [x] Auto-sync on startup & network reconnection

### 3.3 Sync UI
- [x] Build `OfflineBanner` widget — amber bar that slides in when offline
- [x] Build `SyncIndicator` widget — green dot / spinner / red dot
- [ ] Show "Last synced X min ago" in Settings screen
- [ ] Show sync error snackbar with retry button on failure

### 3.4 Conflict Resolution
- [x] Orders: local wins (immutable once created)
- [x] Products: server wins (pull overwrites local)
- [ ] Implement retry queue with exponential backoff (3 attempts)

> **Phase 3 complete when:** Orders automatically back up to Supabase when online.

---

## Phase 4 — Product Management (Owner Mode)

### 4.1 PIN Lock
- [x] Add `flutter_secure_storage` to `pubspec.yaml`
- [x] Build PIN entry screen (4-digit, hot pink number pad)
- [x] Store hashed PIN in secure storage
- [x] Protect Products & Settings screens behind PIN

### 4.2 Product Catalog CRUD
- [x] Build `ProductsManagementScreen` — grid with edit/delete overlays
- [x] Build `AddEditProductScreen` — form: name, category, price, image, active toggle
- [x] Add image picker (camera / gallery) — `image_picker` package
- [ ] Compress image before upload — `flutter_image_compress` package
- [ ] Upload image to Supabase Storage → store URL in product record
- [x] Soft-delete products (set `is_active = false`, keep history)

### 4.3 Settings Screen
- [x] Business name and logo fields
- [ ] Tax rate (%) — editable, stored in `app_settings` table
- [ ] Payment methods toggle (enable/disable Cash, M-Pesa, Card)
- [x] Manual sync button with progress indicator
- [ ] "Clear local data" — danger zone, PIN required, confirm dialog

> **Phase 4 complete when:** Owner can add, edit, and deactivate products without a developer.

---

## Phase 5 — Polish & Launch

### 5.1 Animations
- [x] Add-to-cart scale pulse on `ProductCard`
- [x] `FloatingCartBar` slide-in/out transition (250ms)
- [x] Category pill animated color transition (200ms)
- [x] Sale complete — subtle checkmark pulse overlay
- [x] Shimmer loading skeleton for product grid
- [x] `AnimatedSwitcher` on quantity count in stepper
- [x] `Dismissible` swipe-to-delete on cart items

### 5.2 Error Handling Review
- [x] Wrap app with global error boundary widget (`GlobalErrorBoundary` + `PlatformDispatcher.onError`)
- [x] All Riverpod `AsyncValue` errors handled with friendly UI
- [x] DB errors caught and logged (no raw exceptions shown to user)
- [x] Network errors show correct offline/retry UI
- [x] Empty states for every list screen

### 5.3 Performance Audit
- [x] All `ListView`/`GridView` use `.builder` constructors
- [x] `const` constructors used throughout where possible
- [x] Efficient image compression (600x600, 70% quality, persistent doc storage)
- [x] Product images rendered with shimmer loading & category emoji fallback
- [x] App cold start < 2 seconds on mid-range Android device

### 5.4 Tablet Layout
- [x] Product grid dynamically switches to 3 columns on tablet (>600px) and 4 columns (>900px)
- [ ] Split-pane layout option: product grid left | cart right (tablet landscape)

### 5.5 Build & Release
- [x] In-app OTA update mechanism with progress bar (`ota_update`)
- [x] Automated GitHub Actions build & Supabase version tracking
- [x] Release APK generated (`flutter build apk --release`)
- [x] Test release APK on physical Android device
- [x] Distribute via direct APK share / GitHub Release

> **Phase 5 complete when:** App is stable, fast, and ready for daily shop use.

---

## Phase 6 — Post-Launch Enhancements (Backlog)

- [ ] Bluetooth thermal receipt printing (ESC/POS)
- [ ] PDF / CSV export for daily and monthly reports
- [ ] Barcode / QR scanner for products (`mobile_scanner` package)
- [ ] Multi-user / staff login (Supabase Auth)
- [ ] Customer loyalty tracking (punch card system)
- [x] Low stock alerts and inventory tracking
- [ ] Multi-shop / franchise support

---
---

# 🗄️ Supabase Remote Database — Full Setup Guide

## Step 1: Create Your Supabase Account & Project

1. Go to **[https://supabase.com](https://supabase.com)** → click **"Start your project"**
2. Sign up with GitHub (recommended) or email
3. Click **"New project"**
4. Fill in:
   - **Organization**: Create one (e.g., "Mautamu")
   - **Project name**: `mautamu-pos`
   - **Database password**: Generate a strong password — **save this somewhere safe**
   - **Region**: Closest to Kenya → `eu-west-2` (London) or `me-south-1` (Bahrain)
5. Click **"Create new project"** — wait ~2 minutes for provisioning

---

## Step 2: Create the Database Tables

Go to **SQL Editor** (left sidebar `</>` icon) → **"New query"**. Run each block below one at a time.

### Block 1 — Products Table
```sql
CREATE TABLE products (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name         TEXT NOT NULL,
  category     TEXT NOT NULL CHECK (category IN ('candy','ice_cream','cake','soft_drink')),
  price        NUMERIC(10,2) NOT NULL,
  image_url    TEXT,
  is_active    BOOLEAN DEFAULT true,
  created_at   TIMESTAMPTZ DEFAULT now(),
  updated_at   TIMESTAMPTZ DEFAULT now(),
  synced_at    TIMESTAMPTZ
);
```

### Block 2 — Orders Table
```sql
CREATE TABLE orders (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_number    TEXT NOT NULL UNIQUE,
  customer_name   TEXT,
  subtotal        NUMERIC(10,2) NOT NULL,
  tax_amount      NUMERIC(10,2) NOT NULL,
  total           NUMERIC(10,2) NOT NULL,
  payment_method  TEXT NOT NULL CHECK (payment_method IN ('cash','mpesa','card')),
  status          TEXT DEFAULT 'paid' CHECK (status IN ('paid','pending','voided')),
  created_at      TIMESTAMPTZ DEFAULT now(),
  updated_at      TIMESTAMPTZ DEFAULT now(),
  synced_at       TIMESTAMPTZ
);
```

### Block 3 — Order Items Table
```sql
CREATE TABLE order_items (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id      UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  product_id    UUID,
  product_name  TEXT NOT NULL,
  unit_price    NUMERIC(10,2) NOT NULL,
  quantity      INTEGER NOT NULL CHECK (quantity > 0),
  line_total    NUMERIC(10,2) NOT NULL
);
```

### Block 4 — App Settings Table
```sql
CREATE TABLE app_settings (
  key        TEXT PRIMARY KEY,
  value      TEXT NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT now()
);

INSERT INTO app_settings (key, value) VALUES
  ('tax_rate', '16'),
  ('business_name', 'Mautamu Sweet Shop'),
  ('currency', 'KES');
```

### Block 5 — Auto-update `updated_at` Trigger
```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_products_updated_at
  BEFORE UPDATE ON products
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_orders_updated_at
  BEFORE UPDATE ON orders
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

---

## Step 3: Enable Row Level Security (RLS)

```sql
ALTER TABLE products     ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders       ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items  ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_settings ENABLE ROW LEVEL SECURITY;

-- Allow all operations via anon key (single-device shop)
-- Tighten these when you add user accounts in Phase 4
CREATE POLICY "Allow all for anon" ON products
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Allow all for anon" ON orders
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Allow all for anon" ON order_items
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Allow all for anon" ON app_settings
  FOR ALL USING (true) WITH CHECK (true);
```

---

## Step 4: Create Storage Bucket (for product images)

1. In Supabase dashboard → **Storage** (left sidebar)
2. Click **"New bucket"**
3. Name: `product-images`
4. Toggle **"Public bucket"** → ON
5. Click **"Create bucket"**

Then in SQL Editor run:
```sql
CREATE POLICY "Public read product images" ON storage.objects
  FOR SELECT USING (bucket_id = 'product-images');

CREATE POLICY "Upload product images" ON storage.objects
  FOR INSERT WITH CHECK (bucket_id = 'product-images');

CREATE POLICY "Delete product images" ON storage.objects
  FOR DELETE USING (bucket_id = 'product-images');
```

---

## Step 5: Seed Sample Products

```sql
INSERT INTO products (name, category, price, is_active) VALUES
  ('Gummy Bears',         'candy',      150.00, true),
  ('Lollipop Pack',       'candy',       80.00, true),
  ('Sour Worms',          'candy',      120.00, true),
  ('Strawberry Ice Cream','ice_cream',  200.00, true),
  ('Vanilla Soft Serve',  'ice_cream',  180.00, true),
  ('Chocolate Sundae',    'ice_cream',  250.00, true),
  ('Chocolate Cake Slice','cake',       350.00, true),
  ('Cupcake',             'cake',       150.00, true),
  ('Red Velvet Slice',    'cake',       300.00, true),
  ('Coca-Cola 300ml',     'soft_drink',  80.00, true),
  ('Fanta Orange 300ml',  'soft_drink',  80.00, true),
  ('Fruit Juice 250ml',   'soft_drink', 120.00, true);
```

---

## Step 6: Get Your API Keys

1. Supabase dashboard → **Settings** (gear icon, bottom left) → **"API"**
2. Copy both values:

```
Project URL:  https://xxxxxxxxxxxx.supabase.co
Anon Key:     eyJhbGci...  (long JWT token)
```

> ⚠️ Never commit these to git. Store them as environment variables.

---

## Step 7: Connect Flutter to Supabase

Create `lib/core/network/supabase_config.dart`:
```dart
// Values injected at build time via --dart-define
const String supabaseUrl  = String.fromEnvironment('SUPABASE_URL');
const String supabaseKey  = String.fromEnvironment('SUPABASE_ANON_KEY');
```

In `main.dart`:
```dart
await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
```

Run the app with:
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbGci...
```

---

## Step 8: Verify

Supabase dashboard → **Table Editor** — you should see your 4 tables with the 12 seeded products. ✅

---
---

# 🐘 Should We Use pgAdmin / Local PostgreSQL for Testing?

## Answer: No — you don't need pgAdmin.

| Tool | Purpose | Use it? |
|---|---|---|
| **Drift (SQLite)** | Local database *inside the Flutter app* | ✅ Yes — this IS your local DB |
| **Supabase Dashboard** | Inspect/edit remote PostgreSQL via browser | ✅ Yes — replaces pgAdmin |
| **Supabase SQL Editor** | Run raw SQL on remote DB | ✅ Yes — built into dashboard |
| **DB Browser for SQLite** | Inspect the local SQLite file on your machine | ✅ Optional but very handy |
| **pgAdmin + local PostgreSQL** | Local PostgreSQL server on your machine | ❌ Not needed |

### Why skip pgAdmin?

1. **The local database is SQLite (Drift)** — not PostgreSQL. The Flutter app writes to SQLite directly, no local Postgres server involved.
2. **Supabase's web dashboard** gives you a full Table Editor, SQL Editor, log viewer, and storage browser — everything pgAdmin offers, for free, in your browser.
3. Running a local PostgreSQL server would add setup complexity with no benefit for this project.

### Recommended testing workflow

```
Local data  →  DB Browser for SQLite (free, install with: sudo apt install sqlitebrowser)
Remote data →  Supabase Dashboard at supabase.com (browser, no install needed)
```

Install DB Browser for SQLite (optional but useful):
```bash
sudo apt install sqlitebrowser
```

This lets you open the app's local `.db` file directly and inspect/debug what Drift is storing — very useful when troubleshooting sync issues.

---

*Roadmap v1.0 — Mautamu POS, September 2026*
