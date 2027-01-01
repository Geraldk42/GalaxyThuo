-- =============================================================================
-- Multi-Shop Inventory, Stock Transfers, Owner Consumption & Custom Categories
-- =============================================================================

-- 1. Shops Table
CREATE TABLE IF NOT EXISTS public.shops (
    id TEXT NOT NULL,
    user_id UUID NOT NULL REFERENCES auth.users(id) DEFAULT auth.uid(),
    name TEXT NOT NULL,
    location TEXT,
    is_main BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, id)
);

CREATE INDEX IF NOT EXISTS idx_shops_user_id ON public.shops(user_id);

DROP TRIGGER IF EXISTS update_shops_updated_at ON public.shops;
CREATE TRIGGER update_shops_updated_at
    BEFORE UPDATE ON public.shops
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.shops ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all access to shops" ON public.shops;
CREATE POLICY "Allow all access to shops" ON public.shops FOR ALL USING (true) WITH CHECK (true);

-- 2. Shop Inventory Table (Per-shop stock quantities)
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

CREATE INDEX IF NOT EXISTS idx_shop_inventory_shop ON public.shop_inventory(user_id, shop_id);
CREATE INDEX IF NOT EXISTS idx_shop_inventory_product ON public.shop_inventory(user_id, product_id);

DROP TRIGGER IF EXISTS update_shop_inventory_updated_at ON public.shop_inventory;
CREATE TRIGGER update_shop_inventory_updated_at
    BEFORE UPDATE ON public.shop_inventory
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.shop_inventory ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all access to shop_inventory" ON public.shop_inventory;
CREATE POLICY "Allow all access to shop_inventory" ON public.shop_inventory FOR ALL USING (true) WITH CHECK (true);

-- 3. Stock Transfers Table (Cashier requests & Owner direct transfers)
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
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'completed')),
    requested_by_id TEXT NOT NULL,
    requested_by_name TEXT NOT NULL,
    approved_by_id TEXT,
    approved_by_name TEXT,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    PRIMARY KEY (user_id, id)
);

CREATE INDEX IF NOT EXISTS idx_stock_transfers_user_status ON public.stock_transfers(user_id, status);
CREATE INDEX IF NOT EXISTS idx_stock_transfers_created ON public.stock_transfers(created_at DESC);

DROP TRIGGER IF EXISTS update_stock_transfers_updated_at ON public.stock_transfers;
CREATE TRIGGER update_stock_transfers_updated_at
    BEFORE UPDATE ON public.stock_transfers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.stock_transfers ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all access to stock_transfers" ON public.stock_transfers;
CREATE POLICY "Allow all access to stock_transfers" ON public.stock_transfers FOR ALL USING (true) WITH CHECK (true);

-- 4. Stock Consumptions Table (Owner stock consumption audit trail)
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

CREATE INDEX IF NOT EXISTS idx_stock_consumptions_user_created ON public.stock_consumptions(user_id, created_at DESC);

ALTER TABLE public.stock_consumptions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all access to stock_consumptions" ON public.stock_consumptions;
CREATE POLICY "Allow all access to stock_consumptions" ON public.stock_consumptions FOR ALL USING (true) WITH CHECK (true);

-- 5. Custom Product Categories Table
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

DROP TRIGGER IF EXISTS update_product_categories_updated_at ON public.product_categories;
CREATE TRIGGER update_product_categories_updated_at
    BEFORE UPDATE ON public.product_categories
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.product_categories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all access to product_categories" ON public.product_categories;
CREATE POLICY "Allow all access to product_categories" ON public.product_categories FOR ALL USING (true) WITH CHECK (true);

-- 6. Staff Shop Assignment & Orders Shop Scoping
ALTER TABLE public.staff_members ADD COLUMN IF NOT EXISTS shop_id TEXT;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS shop_id TEXT;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS shop_name TEXT;

-- 7. Allow Custom Categories in public.products (drop legacy fixed CHECK constraint)
DO $$
DECLARE
    constraint_name TEXT;
BEGIN
    SELECT conname INTO constraint_name
    FROM pg_constraint
    WHERE conrelid = 'public.products'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) LIKE '%category%';
    IF constraint_name IS NOT NULL THEN
        EXECUTE format('ALTER TABLE public.products DROP CONSTRAINT %I', constraint_name);
    END IF;
END $$;

NOTIFY pgrst, 'reload schema';
