---
version: 2.0-proposal
name: Mautamu-Apple-Inspired-Design-System
description: A restrained, high-contrast commercial POS interface pairing Apple's clean industrial design principles with Mautamu's signature pink brand identity. UI chrome recedes into calm neutral canvases (#F5F5F7 and #FFFFFF) framed by 1px crisp hairlines (#E5E5EA). The signature pink (#E11D48 / #E91E8C) is preserved but disciplined—elevated to a single, purposeful interactive action color rather than a saturated wash. Decorative emoji clutter is eliminated from navigation, headers, and administrative cards, strictly preserved only as product illustration fallbacks. Layouts are un-cramped with generous horizontal breathing room, eliminating text truncation across settings and product lists.

colors:
  # ── Primary Signature Accent ("Keep the Pink") ───────────────────────────
  primary: "#E11D48"                 # Signature Mautamu Rose Pink (Buttons, Active Pills, Badges)
  primary-hover: "#BE123C"           # Pressed / Active State
  primary-tint: "#FFF1F2"            # 4% Soft Rose Tint (Selected list items, active chip fill)
  primary-on-dark: "#FB7185"         # High-legibility pink for dark surfaces

  # ── Apple Industrial Neutrals ─────────────────────────────────────────────
  ink: "#1D1D1F"                     # Apple Primary Ink (Headlines, titles, financial totals)
  ink-secondary: "#6E6E73"           # Apple Secondary Ink (Subtitles, metadata, form labels)
  ink-muted: "#86868B"               # Apple Tertiary Ink (Search placeholders, inactive icons)
  ink-disabled: "#AEAEB2"            # Inactive / archived state

  # ── Canvas & Surfaces ────────────────────────────────────────────────────
  canvas: "#F5F5F7"                  # Apple Off-White Parchment (Clean, glare-free background)
  surface: "#FFFFFF"                 # Pure White (Cards, bottom sheets, dialog modals)
  surface-inset: "#F2F2F7"           # Grouped list container fill (iOS Settings style)
  surface-card-hover: "#FAFAFC"      # Subtle hover / ink touch feedback
  surface-translucent: "rgba(255, 255, 255, 0.88)" # Frosted glass header blur

  # ── Hairlines & Dividers (Zero Heavy Shadows) ────────────────────────────
  hairline: "#E5E5EA"                # Crisp 1px card border and outer divider
  hairline-subtle: "#F2F2F7"         # Grouped table row separator
  hairline-focused: "#CBD5E1"        # Active input border

  # ── Category Tints (Product Fallbacks Only) ──────────────────────────────
  category-candy: "#FCE7F3"          # Muted Rose Cream (🍬)
  category-ice-cream: "#E0F2FE"      # Glacier Sky (🍦)
  category-cake: "#FEF3C7"           # Warm Brioche (🎂)
  category-drink: "#DCFCE7"          # Crisp Mint (🥤)
  category-default: "#F3E8FF"        # Lavender Sweet (🧁)

  # ── Semantic System Status ───────────────────────────────────────────────
  success: "#34C759"                 # Apple System Green (Paid, synced, in-stock)
  success-tint: "#E8F9ED"            # Subtle green pill fill
  warning: "#FF9500"                 # Apple System Orange (Low stock alert)
  warning-tint: "#FFF6E8"            # Subtle orange pill fill
  danger: "#FF3B30"                  # Apple System Red (Out of stock, delete)
  danger-tint: "#FFEBEA"             # Subtle red pill fill
  mpesa-green: "#00A859"             # Kenya M-Pesa Official Brand Green

typography:
  headline-hero:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: -0.4px
  screen-title:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontSize: 20px
    fontWeight: 700
    lineHeight: 1.25
    letterSpacing: -0.2px
  card-title:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: -0.1px
  financial-price:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontFeatures: ["tnum"]           # Tabular figures (equal width digits 0-9)
    fontSize: 16px
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: 0px
  financial-display:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontFeatures: ["tnum"]
    fontSize: 28px
    fontWeight: 700
    lineHeight: 1.1
    letterSpacing: -0.5px
  body:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.45
    letterSpacing: -0.1px
  body-strong:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: -0.1px
  caption:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 1.35
    letterSpacing: 0px
  pill-label:
    fontFamily: "Inter, -apple-system, system-ui, sans-serif"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: 0.1px

rounded:
  sm: 8px                            # Small tags, step buttons
  md: 12px                           # Input fields, thumbnail corners
  lg: 16px                           # Inset grouped cards, product cards
  xl: 22px                           # Bottom sheets, dialog modals
  pill: 9999px                       # Category tabs, status badges, action buttons

spacing:
  xxs: 4px
  xs: 8px
  sm: 12px
  md: 16px
  lg: 20px
  xl: 24px
  xxl: 32px
---

# Mautamu POS — Suggested Redesign Blueprint

## 1. Executive Summary & Design Vision

### The Core Problem in the Current Design
As observed:
1. **"Too Vibecoded & Chaotic":** Saturated hot pink (`#FF1493`) washes over backgrounds, gradients, borders, buttons, and text simultaneously, making the UI feel like an amateur novelty toy rather than a professional commercial POS.
2. **Emoji Saturation:** Emojis are currently pasted everywhere—app titles, settings banners, payment options, reports, buttons, and alert callouts.
3. **Severe Text Truncation & Cramped Layouts:** 
   - On the **Settings Screen**, the AppBar title `"Store Settings"` is squished by wide action badges and cut in half.
   - On the **Products Management Screen**, product cards are constrained horizontally by trailing switches and buttons, causing product titles, prices, and stock badges to clip and cut in half.

### The New Direction: "Apple Retail Precision + Mautamu Signature Pink"
We adopt Apple's design philosophy from [`DESIGN-apple.md`](file:///home/gerald/AndroidStudioProjects/mautamu/DESIGN-apple.md):
- **UI Chrome Recedes:** The interface uses calm, clean neutral canvases (`#F5F5F7` and pure white `#FFFFFF`) so inventory and numbers stand out crisply.
- **"We Keep the Pink":** The signature Mautamu pink (`#E11D48`) is preserved as the **single, high-contrast interactive accent color** (like Apple’s Action Blue `#0066cc`). It is used with purpose—on primary action buttons, selected filter pills, and key totals.
- **Emoji Discipline:** Emojis are removed from all system chrome, navigation, headers, and settings. Emojis remain **strictly** as friendly product visual fallbacks when an item does not have a camera photo.
- **Un-Cramping & Generous Whitespace:** Every title, price, and card is given structural space with dedicated vertical hierarchy, ensuring **zero text clipping** on any screen size.

---

## 2. Core Design Disciplines

### 2.1 Color Discipline: How We "Keep the Pink"
Instead of saturating everything in pink:
- **Canvas:** Pure Apple Parchment (`#F5F5F7`), clean and glare-free.
- **Cards:** Pure White (`#FFFFFF`) with 1px hairline border (`#E5E5EA`). No pink glow shadows.
- **The Pink Accent (`#E11D48`):**
  - Used for the primary `"Charge KSh X"` checkout button.
  - Used for the selected category pill in the filter bar.
  - Used for the Cart floating badge and key active highlights.
  - Pressed state smoothly darkens to `#BE123C`.

### 2.2 Emoji Discipline
| Area | Current Implementation | Redesign Rule |
| :--- | :--- | :--- |
| **Product Card Visual** | Emoji fallback when no photo (e.g. 🍬, 🍦) | **PRESERVED.** Emojis look great here as illustrative product thumbnails. |
| **Category Filter Tabs** | `🍬 Candy`, `🍦 Ice Cream` | **STREAMLINED.** Use clean text labels (`Candy`, `Ice Cream`, `Cakes`, `Drinks`) or elegant monochrome vector icons. |
| **Payment Options** | `💵 Cash`, `📱 M-Pesa`, `💳 Card` | **REPLACED.** Use crisp Material/SVG vector icons (`Icons.payments_outlined`, M-Pesa brand glyph, `Icons.credit_card_outlined`). |
| **Settings & Alerts** | `⚠️ Security Alert`, `🏪 Store Profile` | **REPLACED.** Use subtle Apple-style SF/Material icons inside tinted circular icon badges. |
| **Operator Badges** | `👑 Store Owner`, `💼 Cashier 1` | **STREAMLINED.** Use crisp miniature role tags (`OWNER`, `CASHIER`) without distracting emojis. |

---

## 3. Screen-by-Screen Un-Cramping & Redesign

### 3.1 Resolving the "Store Settings" Cut-Off Text in Settings
**Current Issue:**
The AppBar places `"Store Settings"` (fontSize 20, bold) in the title, while the actions row holds `OperatorBadge` (very wide) + `SyncIndicator`. On narrow devices, the title has fewer than 120dp of space and is cut in half.

**Apple-Inspired Solution:**
1. **Large Title Pattern (iOS Style):**
   - The AppBar is clean and minimal.
   - The title `"Store Settings"` moves to a bold section header inside the scroll view (`headline-hero`, 28sp), giving it 100% horizontal width. It can **never** be cut in half.
2. **Compact Status Header:**
   - The Operator and Sync indicators are grouped into a clean, unified top utility pill row:
     `[ 🟢 Synced • Store Owner ]`
3. **Inset-Grouped Settings Cards (iOS Settings Style):**
   - Replace disconnected floating boxes with Apple-style inset grouped cards (`surface: #FFFFFF` inside `canvas: #F5F5F7` with `1px hairline: #E5E5EA`).
   - Group 1: **Security & Staff PINs**
   - Group 2: **Tax & Payment Methods**
   - Group 3: **Thermal Printer & Hardware**
   - Group 4: **Cloud Backup & System Updates**

```
┌────────────────────────────────────────────────────────┐
│  Settings                                  [Owner 🟢] │
│                                                        │
│  SECURITY & STAFF                                      │
│  ┌──────────────────────────────────────────────────┐  │
│  │ 🔑  Master Owner PIN                   1234  >   │  │
│  │ ──────────────────────────────────────────────── │  │
│  │ 👥  Staff Directory               2 Active   >   │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  TAX & PAYMENTS                                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │ 🧾  Value Added Tax (VAT)              16%   >   │  │
│  │ ──────────────────────────────────────────────── │  │
│  │ 💳  Payment Methods             Cash, M-Pesa >   │  │
│  └──────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────┘
```

---

### 3.2 Resolving the Cramped Product Management List
**Current Issue:**
In `products_management_screen.dart`, each row places:
`[Thumbnail] [Name + Active Tag + Price + Stock Pill] [Restock Btn] [Switch] [3-Dots]`
The right-hand action column consumes 130dp, leaving the middle column cramped so the product name and price get cut in half.

**Apple-Inspired Solution:**
1. **Two-Row Card Architecture:**
   - Don't cram all buttons into one horizontal row.
   - **Row 1 (Identity & Price):** Thumbnail (44×44dp), Product Title (bold, full width), and Formatted Price.
   - **Row 2 (Status & Quick Actions):** Clean stock pill (`12 in stock`), active badge, and spaced action buttons (`Restock`, `Edit`, `More`).
2. **Generous Spacing:**
   - Card height expands to a comfortable 84dp.
   - Titles are allowed 2 full lines of text without truncation.

```
┌────────────────────────────────────────────────────────┐
│ ┌────┐  Classic Strawberry Cupcake                     │
│ │ 🎂 │  KSh 250.00                                     │
│ └────┘  ─────────────────────────────────────────────  │
│         [● 25 in stock]   [Active]      [+ Restock] [⋮]│
└────────────────────────────────────────────────────────┘
```

---

### 3.3 Redesigning the Sell Screen (`/sell`)
**Goal:** Clean, museum-gallery product catalog where the items speak and the chrome recedes.

1. **Top Bar:**
   - Clean off-white background (`#F5F5F7`).
   - Mautamu brand mark in refined charcoal (`#1D1D1F`) with a tiny rose-pink accent dot.
   - Search bar styled as Apple pill search (`#FFFFFF` background, 1px `#E5E5EA` hairline, `#86868B` placeholder text).
   - Camera barcode trigger as a sleek circular utility button (`40 × 40 dp`).
2. **Category Filter (Segmented Pill Strip):**
   - Replaces clunky StadiumBorder chips with sleek Apple-style segmented pills.
   - **Unselected:** Transparent, `#6E6E73` text.
   - **Selected:** Solid Mautamu Pink (`#E11D48`), crisp white text, soft tactile feedback.
3. **Product Grid:**
   - 2 columns on phones, 3–4 columns on tablets.
   - Cards use `#FFFFFF` background with crisp 1px `#E5E5EA` border and zero black drop shadow.
   - Upper half: 1:1 image area with category pastel tint and emoji fallback or photography.
   - Lower half: Clean product title, tabular price in `#1D1D1F`, and a sleek circular `(+)` pill button in Mautamu pink.
4. **Floating Cart Bar:**
   - Apple Pay-inspired floating pill bar resting 16dp above the bottom nav.
   - Background: High-contrast Dark Charcoal (`#1D1D1F`) or Solid Rose Pink (`#E11D48`).
   - Clean tabular subtotal display (`KSh 1,450.00`) with zero font jitter.

```
┌────────────────────────────────────────────────────────┐
│  Mautamu.            [🔍 Search treats...]     [📷] [●]│
│  [ All ]  [ Candy ]  [ Ice Cream ]  [ Cakes ]  [ Drinks]│
│                                                        │
│  ┌──────────────────┐    ┌──────────────────┐          │
│  │ ┌──────────────┐ │    │ ┌──────────────┐ │          │
│  │ │      🍦      │ │    │ │      🎂      │ │          │
│  │ └──────────────┘ │    │ └──────────────┘ │          │
│  │ Vanilla Cone     │    │ Caramel Cake     │          │
│  │ KSh 120.00   (+) │    │ KSh 450.00   (+) │          │
│  └──────────────────┘    └──────────────────┘          │
│                                                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │  🛒  3 Items               KSh 690.00  Review >  │  │
│  └──────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────┘
```

---

### 3.4 Review Cart & Checkout Screen (`/checkout`)
1. **Clean Receipt Ledger:**
   - Items listed with clear monospace price alignment on the right.
   - Touch-friendly `[ - ]` and `[ + ]` pill controls with 36dp touch targets.
2. **Modern Payment Method Cards:**
   - 3 elegant segmented cards replacing the blush-pink boxes:
     - 💵 **Cash** (with preset quick-tender pills: `Exact`, `+500`, `+1,000`).
     - 📱 **M-Pesa** (with official M-Pesa green accent).
     - 💳 **Card** (with terminal prompt indicator).
   - Selected card has a crisp 2px Mautamu pink border with `#FFF1F2` subtle surface tint.
3. **Primary Action CTA:**
   - Full-width bottom button: `Charge KSh 1,250.00` in `#E11D48` with `rounded: pill`.

---

## 4. Typography & Financial Tabular Numbers

### 4.1 Tabular Numerical Alignment
Financial numbers must never jump or jitter when updating. The new system enforces:
```dart
GoogleFonts.inter(
  fontFeatures: const [FontFeature.tabularFigures()],
  fontWeight: FontWeight.w700,
  fontSize: 16,
  color: AppColors.ink,
)
```
Every digit from `0` to `9` occupies identical horizontal space, providing rock-solid visual alignment across ticket lists and receipt columns.

---

## 5. Summary of Key Upgrades

| Screen / Component | Current Design ("Vibecoded") | Suggested Redesign ("Apple Clean + Pink") |
| :--- | :--- | :--- |
| **Primary Color** | Saturated neon `#FF1493` on everything | Disciplined `#E11D48` used strictly for primary actions & active tabs |
| **Canvas Background** | Tinted pink `#FFF5F8` (washed out) | Calm Apple Parchment `#F5F5F7` (crisp, professional contrast) |
| **Surfaces & Cards** | Inconsistent drop shadows & glow | Pure `#FFFFFF` with 1px `#E5E5EA` hairlines |
| **Settings AppBar Title**| Cut in half against wide badges | Large iOS Title inside body (`headline-hero`), zero clipping |
| **Product Management** | Middle column cramped & text cut in half | Two-row spacious card layout with full name visibility |
| **Emoji Usage** | Pasted across titles, buttons & alerts | **Strictly preserved only for product illustration fallbacks** |
| **Pricing Figures** | Variable-width digits with layout jitter | Tabular figures (`tnum`) for rock-solid financial alignment |
| **Settings Layout** | Loose disconnected cards | Inset-grouped cards (Apple iOS Settings style) |

---

*This document defines the blueprint for the Mautamu POS professional UI overhaul.*
