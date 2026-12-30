-- Add the owner key expected by the app's cross-device product and order sync.
-- Existing rows are deliberately not assigned automatically: confirm the owner
-- before running the backfill below so records are not attributed to the wrong store.
ALTER TABLE public.products
    ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) DEFAULT auth.uid();

ALTER TABLE public.orders
    ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id) DEFAULT auth.uid();

CREATE INDEX IF NOT EXISTS idx_products_user_id ON public.products(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_user_id ON public.orders(user_id);

-- In Supabase SQL Editor, replace the placeholder with the store owner's Auth user UUID,
-- then run these statements to make existing catalog and order rows sync to new devices:
-- UPDATE public.products SET user_id = '<OWNER_AUTH_USER_UUID>' WHERE user_id IS NULL;
-- UPDATE public.orders SET user_id = '<OWNER_AUTH_USER_UUID>' WHERE user_id IS NULL;

NOTIFY pgrst, 'reload schema';
