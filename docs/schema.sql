-- =============================================================================
-- GALAXYTHUO POS — COMPLETE DATABASE SCHEMA
-- =============================================================================
-- This file documents both the local SQLite (Drift) schema and the remote 
-- Supabase (PostgreSQL) schema used by GalaxyThuo POS.
--
-- Schema Version: 5 (includes multi-shop, stock transfers, consumption audit, custom categories)
-- Last Updated: January 2027
-- =============================================================================

-- =============================================================================
-- 1. LOCAL SQLITE SCHEMA (Drift v4)
-- =============================================================================
-- SQLite database stored locally at: <AppDocumentsDir>/galaxythuo.sqlite
-- Operates 100% offline-first.

-- Products Table
CREATE TABLE IF NOT EXISTS products (
    id TEXT PRIMARY KEY NOT NULL,
    name TEXT NOT NULL,
    category TEXT NOT NULL,                -- 'food' | 'beer' | 'spirits' | 'wine' | 'cocktails' | 'soft_drink'
    price REAL NOT NULL,
    image_url TEXT,                        -- local file path or cloud storage URL
    is_active INTEGER NOT NULL DEFAULT 1,  -- 1 = active, 0 = deactivated
    created_at TEXT NOT NULL,              -- ISO-8601 timestamp
    updated_at TEXT NOT NULL,              -- ISO-8601 timestamp
    synced_at TEXT,                        -- NULL = pending sync, populated when backed up
    stock_quantity INTEGER NOT NULL DEFAULT 0,
    low_stock_threshold INTEGER NOT NULL DEFAULT 5,
    barcode TEXT                           -- Optional EAN-13, UPC, or custom barcode string
);

-- Orders Table
CREATE TABLE IF NOT EXISTS orders (
    id TEXT PRIMARY KEY NOT NULL,
    order_number TEXT NOT NULL,            -- e.g. ORD-1001
    customer_name TEXT,
    subtotal REAL NOT NULL,
    tax_amount REAL NOT NULL,
    total REAL NOT NULL,
    payment_method TEXT NOT NULL,          -- 'cash' | 'mpesa' | 'card'
    status TEXT NOT NULL DEFAULT 'paid',   -- 'paid' | 'pending' | 'voided'
    created_at TEXT NOT NULL,              -- ISO-8601 timestamp
    synced_at TEXT,                        -- NULL = pending sync, populated when backed up
    cashier_id TEXT,                       -- ID of the staff operator who rang up the sale
    cashier_name TEXT                      -- Name of cashier (e.g. 'Cashier 1', 'Store Owner')
);

-- Order Items Table (Denormalized line items for audit integrity)
CREATE TABLE IF NOT EXISTS order_items (
    id TEXT PRIMARY KEY NOT NULL,
    order_id TEXT NOT NULL,                -- Foreign key -> orders(id)
    product_id TEXT,                       -- Foreign key -> products(id) (can be null if product removed)
    product_name TEXT NOT NULL,            -- Preserves snapshot of product name at purchase time
    unit_price REAL NOT NULL,              -- Unit price at purchase time
    quantity INTEGER NOT NULL,             -- Units sold
    line_total REAL NOT NULL,              -- unit_price * quantity
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
);

-- Indices for Fast Querying
CREATE INDEX IF NOT EXISTS idx_products_category ON products(category);
CREATE INDEX IF NOT EXISTS idx_products_barcode ON products(barcode);
CREATE INDEX IF NOT EXISTS idx_products_synced ON products(synced_at);
CREATE INDEX IF NOT EXISTS idx_orders_created ON orders(created_at);
CREATE INDEX IF NOT EXISTS idx_orders_synced ON orders(synced_at);
CREATE INDEX IF NOT EXISTS idx_order_items_order ON order_items(order_id);


-- =============================================================================
-- 2. SUPABASE (REMOTE POSTGRESQL) SCHEMA
-- =============================================================================
-- Remote PostgreSQL database running in Supabase cloud.
-- Backs up sales and allows multi-device restore.

-- Products Table
CREATE TABLE IF NOT EXISTS public.products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) DEFAULT auth.uid(),
    name TEXT NOT NULL,
    category TEXT NOT NULL CHECK (category IN ('food', 'beer', 'spirits', 'wine', 'cocktails', 'soft_drink')),
    price NUMERIC(10, 2) NOT NULL,
    image_url TEXT,
    is_active BOOLEAN DEFAULT true,
    stock_quantity INTEGER DEFAULT 0,
    low_stock_threshold INTEGER DEFAULT 5,
    barcode TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    synced_at TIMESTAMPTZ
);

-- Orders Table
CREATE TABLE IF NOT EXISTS public.orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) DEFAULT auth.uid(),
    order_number TEXT NOT NULL UNIQUE,
    customer_name TEXT,
    subtotal NUMERIC(10, 2) NOT NULL,
    tax_amount NUMERIC(10, 2) NOT NULL,
    total NUMERIC(10, 2) NOT NULL,
    payment_method TEXT NOT NULL CHECK (payment_method IN ('cash', 'mpesa', 'card')),
    status TEXT DEFAULT 'paid' CHECK (status IN ('paid', 'pending', 'voided')),
    cashier_id TEXT,
    cashier_name TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    synced_at TIMESTAMPTZ
);

-- Order Items Table
CREATE TABLE IF NOT EXISTS public.order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    product_id UUID REFERENCES public.products(id) ON DELETE SET NULL,
    product_name TEXT NOT NULL,
    unit_price NUMERIC(10, 2) NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    line_total NUMERIC(10, 2) NOT NULL
);

-- App Versions Table (Used for In-App OTA Updates)
CREATE TABLE IF NOT EXISTS public.app_versions (
    id TEXT PRIMARY KEY DEFAULT 'latest',
    version_name TEXT NOT NULL,            -- e.g. '1.0.9'
    version_code INTEGER NOT NULL,         -- e.g. 10
    apk_url TEXT NOT NULL,                 -- Public storage URL to download APK
    release_notes TEXT,                    -- User-friendly changelog
    is_mandatory BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- App Settings Table (Key-Value Store)
CREATE TABLE IF NOT EXISTS public.app_settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Staff Members Table (Store Owners & Cashiers scoped by store user_id)
CREATE TABLE IF NOT EXISTS public.staff_members (
    id TEXT NOT NULL,
    user_id UUID NOT NULL REFERENCES auth.users(id) DEFAULT auth.uid(),
    name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('owner', 'cashier')),
    pin_hash TEXT NOT NULL,
    pin_salt TEXT NOT NULL,
    shop_id TEXT,                          -- Assigned shop ID (null = all/main)
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, id)
);

-- Store Profiles Table (DukaFlow SaaS Business Name, Brand Theme & Onboarding)
CREATE TABLE IF NOT EXISTS public.store_profiles (
    user_id UUID PRIMARY KEY REFERENCES auth.users(id) DEFAULT auth.uid(),
    business_name TEXT NOT NULL DEFAULT 'DukaFlow Store',
    theme_color_hex TEXT NOT NULL DEFAULT '#D97706',
    has_warehouse BOOLEAN NOT NULL DEFAULT true,
    onboarding_completed BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- Shops Table (Multi-branch / Warehouse & Retail Shops per Store Owner)
CREATE TABLE IF NOT EXISTS public.shops (
    id TEXT NOT NULL,
    user_id UUID NOT NULL REFERENCES auth.users(id) DEFAULT auth.uid(),
    name TEXT NOT NULL,
    location TEXT,
    shop_type TEXT NOT NULL DEFAULT 'shop' CHECK (shop_type IN ('warehouse', 'shop')),
    is_main BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, id)
);

-- Shop Inventory Table (Per-shop stock quantities)
CREATE TABLE IF NOT EXISTS public.shop_inventory (
    id TEXT NOT NULL,
    user_id UUID NOT NULL REFERENCES auth.users(id) DEFAULT auth.uid(),
    shop_id TEXT NOT NULL,
    product_id TEXT NOT NULL,
    stock_quantity INTEGER NOT NULL DEFAULT 0,
    low_stock_threshold INTEGER NOT NULL DEFAULT 5,
    updated_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, id),
    UNIQUE (user_id, shop_id, product_id)
);

-- Stock Transfers Table (Cashier requests & Owner direct transfers)
CREATE TABLE IF NOT EXISTS public.stock_transfers (
    id TEXT NOT NULL,
    user_id UUID NOT NULL REFERENCES auth.users(id) DEFAULT auth.uid(),
    transfer_number TEXT NOT NULL,
    from_shop_id TEXT NOT NULL,
    from_shop_name TEXT NOT NULL,
    to_shop_id TEXT NOT NULL,
    to_shop_name TEXT NOT NULL,
    product_id TEXT NOT NULL,
    product_name TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'dispatched', 'received', 'rejected', 'completed')),
    requested_by_id TEXT NOT NULL,
    requested_by_name TEXT NOT NULL,
    approved_by_id TEXT,
    approved_by_name TEXT,
    dispatched_by_id TEXT,
    dispatched_by_name TEXT,
    dispatched_at TIMESTAMPTZ,
    received_by_id TEXT,
    received_by_name TEXT,
    received_at TIMESTAMPTZ,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, id)
);

-- Stock Consumptions Table (Owner stock consumption audit trail)
CREATE TABLE IF NOT EXISTS public.stock_consumptions (
    id TEXT NOT NULL,
    user_id UUID NOT NULL REFERENCES auth.users(id) DEFAULT auth.uid(),
    shop_id TEXT NOT NULL,
    shop_name TEXT NOT NULL,
    product_id TEXT NOT NULL,
    product_name TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10, 2) NOT NULL,
    total_value NUMERIC(10, 2) NOT NULL,
    reason TEXT NOT NULL,
    consumed_by_id TEXT NOT NULL,
    consumed_by_name TEXT NOT NULL,
    auth_method TEXT NOT NULL CHECK (auth_method IN ('biometric', 'owner_pin')),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, id)
);

-- Custom Product Categories Table
CREATE TABLE IF NOT EXISTS public.product_categories (
    id TEXT NOT NULL,
    user_id UUID NOT NULL REFERENCES auth.users(id) DEFAULT auth.uid(),
    db_value TEXT NOT NULL,
    label TEXT NOT NULL,
    emoji TEXT NOT NULL DEFAULT '🏷️',
    color_hex TEXT DEFAULT '#D97706',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, id),
    UNIQUE (user_id, db_value)
);

CREATE INDEX IF NOT EXISTS idx_staff_members_user_id ON public.staff_members(user_id);

-- App Crashes & Error Telemetry Table (POS Crash, Error & Device Warning Tiers)
CREATE TABLE IF NOT EXISTS public.app_crashes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    error_message TEXT NOT NULL,
    stack_trace TEXT,
    app_version TEXT,
    severity TEXT DEFAULT 'error',     -- 'fatal' (P0) | 'error' (P1) | 'warning' (P2) | 'info' (P3)
    category TEXT DEFAULT 'code',      -- 'code' | 'device' | 'permission' | 'network' | 'auth'
    context JSONB DEFAULT '{}'::jsonb, -- structured metadata (screen, device details, error codes)
    created_at TIMESTAMPTZ DEFAULT now()
);

-- Tiered Error Telemetry Migration & Performance Indexes
-- Run these queries in Supabase SQL editor to enable tiered query filtering:
-- ALTER TABLE public.app_crashes ADD COLUMN IF NOT EXISTS severity TEXT DEFAULT 'error';
-- ALTER TABLE public.app_crashes ADD COLUMN IF NOT EXISTS category TEXT DEFAULT 'code';
-- ALTER TABLE public.app_crashes ADD COLUMN IF NOT EXISTS context JSONB DEFAULT '{}'::jsonb;
-- CREATE INDEX IF NOT EXISTS idx_app_crashes_severity ON public.app_crashes(severity);
-- CREATE INDEX IF NOT EXISTS idx_app_crashes_category ON public.app_crashes(category);
-- CREATE INDEX IF NOT EXISTS idx_app_crashes_created_at ON public.app_crashes(created_at DESC);

-- Product Barcode Sync Migration
-- Run this query in Supabase SQL editor to allow storing product barcodes:
-- ALTER TABLE public.products ADD COLUMN IF NOT EXISTS barcode TEXT;

-- Multi-Tenant Store Isolation (Store owner links)
-- Existing Supabase projects must run supabase/migrations/20261209120000_add_store_user_id.sql.
-- Then assign any pre-existing rows with NULL user_id to their actual store owner:
-- UPDATE public.products SET user_id = '<OWNER_AUTH_USER_UUID>' WHERE user_id IS NULL;
-- UPDATE public.orders SET user_id = '<OWNER_AUTH_USER_UUID>' WHERE user_id IS NULL;

-- =============================================================================
-- 3. TRIGGERS & POLICIES (Supabase)
-- =============================================================================

-- Auto-update updated_at timestamp trigger
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_products_updated_at ON public.products;
CREATE TRIGGER update_products_updated_at
    BEFORE UPDATE ON public.products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_orders_updated_at ON public.orders;
CREATE TRIGGER update_orders_updated_at
    BEFORE UPDATE ON public.orders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS update_staff_members_updated_at ON public.staff_members;
CREATE TRIGGER update_staff_members_updated_at
    BEFORE UPDATE ON public.staff_members
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Row Level Security (RLS)
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_crashes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.staff_members ENABLE ROW LEVEL SECURITY;

-- Allow authenticated and anon access for store operations
DROP POLICY IF EXISTS "Allow all access to products" ON public.products;
CREATE POLICY "Allow all access to products" ON public.products FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow all access to orders" ON public.orders;
CREATE POLICY "Allow all access to orders" ON public.orders FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow all access to order_items" ON public.order_items;
CREATE POLICY "Allow all access to order_items" ON public.order_items FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Public read app_versions" ON public.app_versions;
CREATE POLICY "Public read app_versions" ON public.app_versions FOR SELECT USING (true);

DROP POLICY IF EXISTS "Allow all access to app_settings" ON public.app_settings;
CREATE POLICY "Allow all access to app_settings" ON public.app_settings FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Allow anon insert to app_crashes" ON public.app_crashes;
CREATE POLICY "Allow anon insert to app_crashes" ON public.app_crashes FOR INSERT WITH CHECK (true);

DROP POLICY IF EXISTS "Allow authenticated read app_crashes" ON public.app_crashes;
CREATE POLICY "Allow authenticated read app_crashes" ON public.app_crashes FOR SELECT USING (true);

DROP POLICY IF EXISTS "Allow all access to staff_members" ON public.staff_members;
CREATE POLICY "Allow all access to staff_members" ON public.staff_members FOR ALL USING (true) WITH CHECK (true);

