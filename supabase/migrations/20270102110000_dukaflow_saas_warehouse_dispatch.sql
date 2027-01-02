-- =============================================================================
-- DukaFlow SaaS: Store Profiles (Brand + Theme), Warehouse & 2-Step Dispatch
-- =============================================================================

-- 1. Store Profiles Table (Business Name, Brand Color Theme, Onboarding State)
CREATE TABLE IF NOT EXISTS public.store_profiles (
    user_id UUID PRIMARY KEY REFERENCES auth.users(id) DEFAULT auth.uid(),
    business_name TEXT NOT NULL DEFAULT 'DukaFlow Store',
    theme_color_hex TEXT NOT NULL DEFAULT '#D97706',
    has_warehouse BOOLEAN NOT NULL DEFAULT true,
    onboarding_completed BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

DROP TRIGGER IF EXISTS update_store_profiles_updated_at ON public.store_profiles;
CREATE TRIGGER update_store_profiles_updated_at
    BEFORE UPDATE ON public.store_profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

ALTER TABLE public.store_profiles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all access to store_profiles" ON public.store_profiles;
CREATE POLICY "Allow all access to store_profiles" ON public.store_profiles FOR ALL USING (true) WITH CHECK (true);

-- 2. Shops: Add shop_type ('warehouse' | 'shop')
ALTER TABLE public.shops ADD COLUMN IF NOT EXISTS shop_type TEXT NOT NULL DEFAULT 'shop';

DO $$
DECLARE
    constraint_name TEXT;
BEGIN
    SELECT conname INTO constraint_name
    FROM pg_constraint
    WHERE conrelid = 'public.shops'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) LIKE '%shop_type%';
    IF constraint_name IS NULL THEN
        ALTER TABLE public.shops ADD CONSTRAINT shops_shop_type_check CHECK (shop_type IN ('warehouse', 'shop'));
    END IF;
END $$;

-- 3. Stock Transfers: Add 2-Step Dispatch & Receipt Paper Trail Columns
ALTER TABLE public.stock_transfers ADD COLUMN IF NOT EXISTS dispatched_by_id TEXT;
ALTER TABLE public.stock_transfers ADD COLUMN IF NOT EXISTS dispatched_by_name TEXT;
ALTER TABLE public.stock_transfers ADD COLUMN IF NOT EXISTS dispatched_at TIMESTAMPTZ;
ALTER TABLE public.stock_transfers ADD COLUMN IF NOT EXISTS received_by_id TEXT;
ALTER TABLE public.stock_transfers ADD COLUMN IF NOT EXISTS received_by_name TEXT;
ALTER TABLE public.stock_transfers ADD COLUMN IF NOT EXISTS received_at TIMESTAMPTZ;

-- Expand status CHECK constraint to include 'dispatched' and 'received'
DO $$
DECLARE
    constraint_name TEXT;
BEGIN
    SELECT conname INTO constraint_name
    FROM pg_constraint
    WHERE conrelid = 'public.stock_transfers'::regclass
      AND contype = 'c'
      AND pg_get_constraintdef(oid) LIKE '%status%';
    IF constraint_name IS NOT NULL THEN
        EXECUTE format('ALTER TABLE public.stock_transfers DROP CONSTRAINT %I', constraint_name);
    END IF;
    ALTER TABLE public.stock_transfers
        ADD CONSTRAINT stock_transfers_status_check
        CHECK (status IN ('pending', 'approved', 'dispatched', 'received', 'rejected', 'completed'));
END $$;

NOTIFY pgrst, 'reload schema';
