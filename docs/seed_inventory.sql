-- =============================================================================
-- GALAXYTHUO POS — INVENTORY SEED SCRIPT
-- Source: docs/Thuo Galaxy Ltd - Price List _ Inventory.xlsx (72 items)
-- =============================================================================
-- HOW TO RUN:
--   1. Make sure you have already run docs/schema.sql in your Supabase SQL Editor.
--   2. Sign up / create your Store Owner account in the app (or Supabase Auth)
--      so that at least one user exists in auth.users.
--   3. Paste this entire script into the Supabase SQL Editor and click "Run".
--
-- NOTES:
--   - SyncEngine scopes products by `user_id`, so this script automatically
--     assigns all seeded products to your Store Owner's auth.users UUID.
--     (If you have multiple users, set `v_owner_email` below.)
--   - Items marked "Crossed out" in the spreadsheet (FAXE, HEINEKEN) are
--     seeded with `is_active = false` so they don't clutter the sell screen
--     unless re-enabled in Product Management.
--   - Counter sundries (SAFARI, SPORTSMAN, MATCH BOX, PANADOL, MARA MOJA) are
--     grouped under 'food' to satisfy the products_category_check constraint.
--   - Safe to re-run: deterministic UUIDs + ON CONFLICT DO UPDATE prevent
--     duplicate rows.
-- =============================================================================

-- Ensure user_id columns exist on products & orders (required by SyncEngine)
ALTER TABLE public.products
    ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) DEFAULT auth.uid();

ALTER TABLE public.orders
    ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) DEFAULT auth.uid();

CREATE INDEX IF NOT EXISTS idx_products_user_id ON public.products(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_user_id ON public.orders(user_id);

NOTIFY pgrst, 'reload schema';

DO $$
DECLARE
    v_user_id UUID; -- Or set directly: := '<OWNER_AUTH_USER_UUID>';
    v_is_active_int BOOLEAN;
    v_item RECORD;
    v_prod_id UUID;
BEGIN
    SELECT id INTO v_user_id FROM auth.users ORDER BY created_at ASC LIMIT 1;

    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'No user found in auth.users. Create/sign in your Store Owner account first, then re-run this script.';
    END IF;

    SELECT (data_type IN ('integer', 'smallint', 'bigint'))
      INTO v_is_active_int
      FROM information_schema.columns
     WHERE table_schema = 'public'
       AND table_name = 'products'
       AND column_name = 'is_active';

    FOR v_item IN
        SELECT * FROM (VALUES
            -- ── Beers & Ciders ────────────────────────────────────────────────
            ('TUSKER Bottle',    'beer',       230.00, 24, true),
            ('TUSKER LITE',      'beer',       250.00, 24, true),
            ('PILSNER Bottle',   'beer',       230.00, 24, true),
            ('TUSKER CIDER',     'beer',       270.00, 24, true),
            ('WHITE CAP',        'beer',       260.00, 24, true),
            ('SMIRNOFF ICE',     'beer',       230.00, 24, true),
            ('G. K',             'beer',       270.00, 24, true),
            ('BALOZI',           'beer',       230.00, 24, true),
            ('SNAPP',            'beer',       230.00, 24, true),
            ('TUSKER CAN',       'beer',       300.00, 24, true),
            ('FAXE',             'beer',       350.00,  0, false), -- Crossed out on sheet
            ('BALOZI CAN',       'beer',       300.00, 24, true),
            ('CIDER CAN',        'beer',       300.00, 24, true),
            ('MALT CAN',         'beer',       300.00, 24, true),
            ('GK CAN',           'beer',       300.00, 24, true),
            ('HEINEKEN',         'beer',       350.00,  0, false), -- Crossed out on sheet

            -- ── Spirits (Quarter / 250ml) ─────────────────────────────────────
            ('¼ RICHOT',         'spirits',    550.00, 12, true),
            ('¼ SMIRNOFF',       'spirits',    230.00, 12, true),
            ('¼ VICEROY',        'spirits',    600.00, 12, true),
            ('¼ GILBEYS',        'spirits',    600.00, 12, true),
            ('¼ KENYA CANE',     'spirits',    350.00, 12, true),
            ('¼ CHROME',         'spirits',    300.00, 12, true),
            ('¼ HUNTERS',        'spirits',    450.00, 12, true),
            ('¼ CAPTAIN M',      'spirits',    450.00, 12, true),
            ('¼ V&A',            'spirits',    400.00, 12, true),
            ('¼ KONYAGI',        'spirits',    400.00, 12, true),
            ('¼ KIBAO',          'spirits',    300.00, 12, true),
            ('¼ BEST GIN',       'spirits',    350.00, 12, true),
            ('¼ BEST WHISKEY',   'spirits',    450.00, 12, true),
            ('¼ BEST CREAM',     'spirits',    500.00, 12, true),
            ('BOND 7 ¼',         'spirits',    550.00, 12, true),

            -- ── Spirits (Half / 375ml-500ml) ──────────────────────────────────
            ('½ SMIRNOFF',       'spirits',    850.00, 10, true),
            ('½ VICEROY',        'spirits',    850.00, 10, true),
            ('½ KENYA CANE',     'spirits',    550.00, 10, true),
            ('½ GILBEYS',        'spirits',    850.00, 10, true),
            ('½ KIBAO',          'spirits',    550.00, 10, true),
            ('½ RICHOT',         'spirits',    850.00, 10, true),
            ('½ BLACK & WHITE',  'spirits',    900.00, 10, true),
            ('½ VAT 69',         'spirits',   1000.00, 10, true),
            ('½ HUNTERS',        'spirits',    650.00, 10, true),

            -- ── Spirits (Three-Quarter / 750ml) ───────────────────────────────
            ('¾ VICEROY',        'spirits',   1600.00,  6, true),
            ('¾ SMIRNOFF',       'spirits',   1600.00,  6, true),
            ('¾ KENYA CANE',     'spirits',   1000.00,  6, true),
            ('¾ CAPTAIN M',      'spirits',   1400.00,  6, true),
            ('¾ W. LAWSON',      'spirits',   1600.00,  6, true),
            ('¾ V&A',            'spirits',   1200.00,  6, true),
            ('¾ KONYAGI',        'spirits',   1000.00,  6, true),
            ('¾ GILBEYS',        'spirits',   1600.00,  6, true),
            ('¾ CHROME',         'spirits',    900.00,  6, true),
            ('¾ KIBAO',          'spirits',    850.00,  6, true),
            ('¾ VAT69',          'spirits',   1600.00,  6, true),
            ('¾ HUNTERS',        'spirits',   1200.00,  6, true),
            ('¾ RICHOT',         'spirits',   1600.00,  6, true),
            ('¾ BEST GIN',       'spirits',   1000.00,  6, true),
            ('¾ BEST WHISKEY',   'spirits',   1200.00,  6, true),
            ('¾ BEST CREAM',     'spirits',   1300.00,  6, true),

            -- ── Wines ─────────────────────────────────────────────────────────
            ('CAPRICE',          'wine',      1000.00, 12, true),
            ('4TH STREET',       'wine',      1200.00, 12, true),

            -- ── Soft Drinks, Water & Energy ───────────────────────────────────
            ('SODA',             'soft_drink',  60.00, 48, true),
            ('DELMONTE',         'soft_drink', 350.00, 12, true),
            ('DASANI 500ML',     'soft_drink',  50.00, 24, true),
            ('WATER 1LTR',       'soft_drink', 100.00, 24, true),
            ('POWER PLAY',       'soft_drink',  10.00, 48, true),
            ('LEMONADE',         'soft_drink',  50.00, 24, true),
            ('RED BULL',         'soft_drink', 250.00, 24, true),
            ('NOVIDA',           'soft_drink',  70.00, 24, true),
            ('GUARANA',          'soft_drink', 230.00, 24, true),

            -- ── Counter Sundries (grouped under 'food') ───────────────────────
            ('SAFARI',           'food',        15.00, 50, true),
            ('SPORTSMAN',        'food',        20.00, 50, true),
            ('MATCH BOX',        'food',         5.00, 50, true),
            ('PANADOL',          'food',        15.00, 30, true), -- Updated from 10 to 15
            ('MARA MOJA',        'food',        15.00, 30, true)  -- Updated from 10 to 15
        ) AS t(name, category, price, stock_quantity, is_active)
    LOOP
        v_prod_id := md5(v_user_id::text || ':' || v_item.name)::uuid;

        IF COALESCE(v_is_active_int, false) THEN
            EXECUTE '
                INSERT INTO public.products (
                    id, user_id, name, category, price, is_active,
                    stock_quantity, low_stock_threshold, created_at, updated_at
                )
                VALUES ($1, $2, $3, $4, $5, $6, $7, 5, now(), now())
                ON CONFLICT (id) DO UPDATE SET
                    category   = EXCLUDED.category,
                    price      = EXCLUDED.price,
                    is_active  = EXCLUDED.is_active,
                    updated_at = now()
            ' USING v_prod_id, v_user_id, v_item.name, v_item.category, v_item.price,
                    (CASE WHEN v_item.is_active THEN 1 ELSE 0 END), v_item.stock_quantity;
        ELSE
            EXECUTE '
                INSERT INTO public.products (
                    id, user_id, name, category, price, is_active,
                    stock_quantity, low_stock_threshold, created_at, updated_at
                )
                VALUES ($1, $2, $3, $4, $5, $6, $7, 5, now(), now())
                ON CONFLICT (id) DO UPDATE SET
                    category   = EXCLUDED.category,
                    price      = EXCLUDED.price,
                    is_active  = EXCLUDED.is_active,
                    updated_at = now()
            ' USING v_prod_id, v_user_id, v_item.name, v_item.category, v_item.price,
                    v_item.is_active, v_item.stock_quantity;
        END IF;
    END LOOP;

    RAISE NOTICE 'Successfully seeded 72 GalaxyThuo products for user_id %', v_user_id;
END $$;
