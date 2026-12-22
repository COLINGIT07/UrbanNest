-- UrbanNest Supabase safe upgrade
-- Run in Supabase SQL Editor against the existing UrbanNest project.
-- This script is additive/idempotent: it does not drop tables or delete rows.
-- It does not change Flutter localization or theme settings; those live in the app.

BEGIN;

-- Product metadata used by the admin editor, catalogue, 360 viewer and rewards.
ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS description text,
  ADD COLUMN IF NOT EXISTS image text,
  ADD COLUMN IF NOT EXISTS color_name text,
  ADD COLUMN IF NOT EXISTS color_image text,
  ADD COLUMN IF NOT EXISTS colors jsonb NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS dimensions jsonb NOT NULL DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS model_3d text,
  ADD COLUMN IF NOT EXISTS ar_model text,
  ADD COLUMN IF NOT EXISTS is_360_enabled boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS is_featured boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'active',
  ADD COLUMN IF NOT EXISTS rating numeric(2,1) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS reviews_count integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS is_reward_gift boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS gift_tier_rank integer;

-- Role and wallet data expected by the app's member and admin flows.
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS role text NOT NULL DEFAULT 'member',
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'active',
  ADD COLUMN IF NOT EXISTS phone text,
  ADD COLUMN IF NOT EXISTS wallet_balance numeric(12,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS address text,
  ADD COLUMN IF NOT EXISTS postcode text;

-- Link app profiles to Supabase Auth without changing the existing bigint profile IDs.
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS auth_user_id uuid;

UPDATE public.users u
SET auth_user_id = au.id
FROM auth.users au
WHERE u.auth_user_id IS NULL
  AND lower(u.email) = lower(au.email);

CREATE UNIQUE INDEX IF NOT EXISTS users_auth_user_id_unique
  ON public.users(auth_user_id) WHERE auth_user_id IS NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'users_auth_user_id_fkey') THEN
    ALTER TABLE public.users
      ADD CONSTRAINT users_auth_user_id_fkey
      FOREIGN KEY (auth_user_id) REFERENCES auth.users(id)
      ON DELETE SET NULL NOT VALID;
  END IF;
END $$;

CREATE OR REPLACE FUNCTION public.link_user_profile_to_auth()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, auth
AS $$
BEGIN
  IF NEW.auth_user_id IS NULL AND NEW.email IS NOT NULL THEN
    SELECT au.id INTO NEW.auth_user_id
    FROM auth.users au
    WHERE lower(au.email) = lower(NEW.email)
    LIMIT 1;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_link_user_profile_to_auth ON public.users;
CREATE TRIGGER trg_link_user_profile_to_auth
BEFORE INSERT OR UPDATE OF email, auth_user_id ON public.users
FOR EACH ROW EXECUTE FUNCTION public.link_user_profile_to_auth();

-- Account preferences are stored on the server so they follow the member across devices.
CREATE TABLE IF NOT EXISTS public.user_preferences (
  user_id bigint PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
  preferred_language text NOT NULL DEFAULT 'en'
    CHECK (preferred_language IN ('en', 'zh', 'ms')),
  theme_palette text NOT NULL DEFAULT 'Classic Gold',
  push_notifications boolean NOT NULL DEFAULT true,
  updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.user_preferences(user_id)
SELECT id FROM public.users
ON CONFLICT (user_id) DO NOTHING;

ALTER TABLE public.user_preferences ENABLE ROW LEVEL SECURITY;
GRANT SELECT, INSERT, UPDATE ON public.user_preferences TO authenticated, service_role;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
     AND NOT EXISTS (
       SELECT 1 FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime'
         AND schemaname = 'public'
         AND tablename = 'user_preferences'
     ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.user_preferences;
  END IF;
END $$;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='user_preferences' AND policyname='user_preferences_owner_select') THEN
    CREATE POLICY user_preferences_owner_select ON public.user_preferences FOR SELECT TO authenticated
      USING (EXISTS (SELECT 1 FROM public.users u WHERE u.id = user_id AND u.auth_user_id = auth.uid()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='user_preferences' AND policyname='user_preferences_owner_insert') THEN
    CREATE POLICY user_preferences_owner_insert ON public.user_preferences FOR INSERT TO authenticated
      WITH CHECK (EXISTS (SELECT 1 FROM public.users u WHERE u.id = user_id AND u.auth_user_id = auth.uid()));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='user_preferences' AND policyname='user_preferences_owner_update') THEN
    CREATE POLICY user_preferences_owner_update ON public.user_preferences FOR UPDATE TO authenticated
      USING (EXISTS (SELECT 1 FROM public.users u WHERE u.id = user_id AND u.auth_user_id = auth.uid()))
      WITH CHECK (EXISTS (SELECT 1 FROM public.users u WHERE u.id = user_id AND u.auth_user_id = auth.uid()));
  END IF;
END $$;

ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS payment_method text DEFAULT 'Cash on Delivery',
  ADD COLUMN IF NOT EXISTS payment_status text DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS order_type text NOT NULL DEFAULT 'purchase',
  ADD COLUMN IF NOT EXISTS voucher_code text,
  ADD COLUMN IF NOT EXISTS discount_amount numeric(10,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS refunded_at timestamptz,
  ADD COLUMN IF NOT EXISTS member_seen_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();

ALTER TABLE public.order_items
  ADD COLUMN IF NOT EXISTS name text,
  ADD COLUMN IF NOT EXISTS image text,
  ADD COLUMN IF NOT EXISTS specification text,
  ADD COLUMN IF NOT EXISTS is_gift boolean NOT NULL DEFAULT false;

UPDATE public.order_items oi
SET name = COALESCE(oi.name, p.name),
    image = COALESCE(oi.image, p.image),
    specification = COALESCE(oi.specification, oi.color)
FROM public.products p
WHERE p.id = oi.product_id
  AND (oi.name IS NULL OR oi.image IS NULL OR oi.specification IS NULL);

-- Keep historical item snapshots on future orders (the app supplies these fields).
ALTER TABLE public.order_items ALTER COLUMN product_id DROP NOT NULL;

-- Contact details for saved delivery addresses.
CREATE TABLE IF NOT EXISTS public.addresses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  label text,
  recipient_name text,
  phone text,
  address_line text NOT NULL,
  city text,
  state text,
  postcode text NOT NULL,
  is_default boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.addresses
  ADD COLUMN IF NOT EXISTS label text,
  ADD COLUMN IF NOT EXISTS recipient_name text,
  ADD COLUMN IF NOT EXISTS phone text,
  ADD COLUMN IF NOT EXISTS address_line text,
  ADD COLUMN IF NOT EXISTS city text,
  ADD COLUMN IF NOT EXISTS state text,
  ADD COLUMN IF NOT EXISTS postcode text,
  ADD COLUMN IF NOT EXISTS is_default boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now();

-- Keep one existing default address per account before enforcing the unique rule.
WITH ranked_defaults AS (
  SELECT id,
         row_number() OVER (PARTITION BY user_id ORDER BY created_at, id) AS rn
  FROM public.addresses
  WHERE is_default
)
UPDATE public.addresses a
SET is_default = false
FROM ranked_defaults d
WHERE a.id = d.id AND d.rn > 1;

CREATE UNIQUE INDEX IF NOT EXISTS addresses_one_default_per_user
  ON public.addresses(user_id) WHERE is_default;
CREATE INDEX IF NOT EXISTS addresses_user_created_idx
  ON public.addresses(user_id, created_at DESC);

-- Chat and notification metadata used by unread counts and delete controls.
ALTER TABLE public.messages
  ADD COLUMN IF NOT EXISTS thread_user_id bigint,
  ADD COLUMN IF NOT EXISTS sender_role text,
  ADD COLUMN IF NOT EXISTS is_read boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS image_url text,
  ADD COLUMN IF NOT EXISTS deleted_for_everyone boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz,
  ADD COLUMN IF NOT EXISTS hidden_for_member boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS hidden_for_staff boolean NOT NULL DEFAULT false;

ALTER TABLE public.notifications
  ADD COLUMN IF NOT EXISTS is_read boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS type text NOT NULL DEFAULT 'general',
  ADD COLUMN IF NOT EXISTS ref_id bigint;

-- Wallet audit trail.
CREATE TABLE IF NOT EXISTS public.wallet_transactions (
  id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  user_id bigint NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  amount numeric(12,2) NOT NULL,
  type text NOT NULL,
  description text,
  order_id bigint REFERENCES public.orders(id) ON DELETE SET NULL,
  reference text,
  balance_after numeric(12,2) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS wallet_transactions_reference_unique
  ON public.wallet_transactions(reference) WHERE reference IS NOT NULL;
CREATE INDEX IF NOT EXISTS wallet_transactions_user_created_idx
  ON public.wallet_transactions(user_id, created_at DESC);

-- Gift claim history. Created after orders/products to keep foreign keys valid.
CREATE TABLE IF NOT EXISTS public.claimed_rewards (
  id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  user_id bigint REFERENCES public.users(id) ON DELETE CASCADE,
  reward_code text NOT NULL,
  tier_rank integer,
  product_id bigint REFERENCES public.products(id) ON DELETE SET NULL,
  redeemed_order_id bigint REFERENCES public.orders(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Tables referenced by the app but absent from the old baseline schema.
CREATE TABLE IF NOT EXISTS public.banners (
  id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  url text NOT NULL,
  type text NOT NULL DEFAULT 'image',
  is_active boolean NOT NULL DEFAULT true,
  title text,
  subtitle text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.calls (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  caller_id bigint NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  callee_id bigint NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  type text NOT NULL DEFAULT 'voice',
  status text NOT NULL DEFAULT 'ringing',
  started_at timestamptz,
  ended_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS calls_callee_status_created_idx
  ON public.calls(callee_id, status, created_at DESC);

CREATE TABLE IF NOT EXISTS public.order_status_history (
  id bigint GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
  order_id bigint NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  old_status text,
  new_status text NOT NULL,
  changed_by text,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS order_status_history_order_created_idx
  ON public.order_status_history(order_id, created_at);

CREATE TABLE IF NOT EXISTS public.reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id bigint NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  username text,
  rating integer NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (product_id, user_id)
);

-- Fill gaps in the old baseline and attach the tables shown as disconnected in the ERD.
ALTER TABLE public.messages
  ADD COLUMN IF NOT EXISTS order_id bigint;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.notifications'::regclass AND conname='notifications_user_id_fkey') THEN
    ALTER TABLE public.notifications ADD CONSTRAINT notifications_user_id_fkey
      FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL NOT VALID;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.messages'::regclass AND conname='messages_sender_id_fkey') THEN
    ALTER TABLE public.messages ADD CONSTRAINT messages_sender_id_fkey
      FOREIGN KEY (sender_id) REFERENCES public.users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.messages'::regclass AND conname='messages_receiver_id_fkey') THEN
    ALTER TABLE public.messages ADD CONSTRAINT messages_receiver_id_fkey
      FOREIGN KEY (receiver_id) REFERENCES public.users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.messages'::regclass AND conname='messages_thread_user_id_fkey') THEN
    ALTER TABLE public.messages ADD CONSTRAINT messages_thread_user_id_fkey
      FOREIGN KEY (thread_user_id) REFERENCES public.users(id) ON DELETE SET NULL NOT VALID;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.messages'::regclass AND conname='messages_order_id_fkey') THEN
    ALTER TABLE public.messages ADD CONSTRAINT messages_order_id_fkey
      FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE SET NULL NOT VALID;
  END IF;
  IF to_regclass('public.reviews') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.reviews'::regclass AND conname='reviews_product_id_fkey') THEN
    ALTER TABLE public.reviews ADD CONSTRAINT reviews_product_id_fkey
      FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.products') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.products'::regclass AND conname='products_category_id_fkey') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_category_id_fkey
      FOREIGN KEY (category_id) REFERENCES public.categories(id) ON DELETE SET NULL NOT VALID;
  END IF;
  IF to_regclass('public.orders') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.orders'::regclass AND conname='orders_user_id_fkey') THEN
    ALTER TABLE public.orders ADD CONSTRAINT orders_user_id_fkey
      FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.cart') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.cart'::regclass AND conname='cart_user_id_fkey') THEN
    ALTER TABLE public.cart ADD CONSTRAINT cart_user_id_fkey
      FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.cart') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.cart'::regclass AND conname='cart_product_id_fkey') THEN
    ALTER TABLE public.cart ADD CONSTRAINT cart_product_id_fkey
      FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.wishlist') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.wishlist'::regclass AND conname='wishlist_user_id_fkey') THEN
    ALTER TABLE public.wishlist ADD CONSTRAINT wishlist_user_id_fkey
      FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.wishlist') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.wishlist'::regclass AND conname='wishlist_product_id_fkey') THEN
    ALTER TABLE public.wishlist ADD CONSTRAINT wishlist_product_id_fkey
      FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.order_items') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.order_items'::regclass AND conname='order_items_order_id_fkey') THEN
    ALTER TABLE public.order_items ADD CONSTRAINT order_items_order_id_fkey
      FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.order_items') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.order_items'::regclass AND conname='order_items_product_id_fkey') THEN
    ALTER TABLE public.order_items ADD CONSTRAINT order_items_product_id_fkey
      FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE SET NULL NOT VALID;
  END IF;
  IF to_regclass('public.order_tracking') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.order_tracking'::regclass AND conname='order_tracking_order_id_fkey') THEN
    ALTER TABLE public.order_tracking ADD CONSTRAINT order_tracking_order_id_fkey
      FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.calls') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.calls'::regclass AND conname='calls_caller_id_fkey') THEN
    ALTER TABLE public.calls ADD CONSTRAINT calls_caller_id_fkey
      FOREIGN KEY (caller_id) REFERENCES public.users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.calls') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.calls'::regclass AND conname='calls_callee_id_fkey') THEN
    ALTER TABLE public.calls ADD CONSTRAINT calls_callee_id_fkey
      FOREIGN KEY (callee_id) REFERENCES public.users(id) ON DELETE CASCADE NOT VALID;
  END IF;
  IF to_regclass('public.order_status_history') IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.order_status_history'::regclass AND conname='order_status_history_order_id_fkey') THEN
    ALTER TABLE public.order_status_history ADD CONSTRAINT order_status_history_order_id_fkey
      FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE NOT VALID;
  END IF;
END $$;

-- Catalogue view used by ApiService and the member home screen.
CREATE OR REPLACE VIEW public.shop_products AS
SELECT * FROM public.products
WHERE status = 'active'
  AND COALESCE(is_reward_gift, false) = false
  AND price > 0;
GRANT SELECT ON public.shop_products TO anon, authenticated;

-- Permission RPC matches the Flutter call get_my_permissions(p_user_id).
CREATE OR REPLACE FUNCTION public.get_my_permissions(p_user_id bigint)
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'role', u.role,
    'status', u.status,
    'permissions', '[]'::jsonb
  )
  FROM public.users u
  WHERE u.id = p_user_id
    AND lower(u.email) = lower(auth.jwt() ->> 'email');
$$;
REVOKE ALL ON FUNCTION public.get_my_permissions(bigint) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_my_permissions(bigint) TO authenticated;

-- Store 360 uploads in the public products bucket; only active admins may upload.
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('products', 'products', true, 104857600,
        ARRAY['image/jpeg','image/png','image/webp','model/gltf-binary'])
ON CONFLICT (id) DO UPDATE
SET public = true,
    file_size_limit = 104857600,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('banners', 'banners', true, 104857600,
        ARRAY['image/jpeg','image/png','image/webp','video/mp4'])
ON CONFLICT (id) DO UPDATE
SET public = true,
    file_size_limit = 104857600,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

CREATE OR REPLACE FUNCTION public.is_urbannest_admin()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.users u
    WHERE lower(u.email) = lower(auth.jwt() ->> 'email')
      AND (lower(COALESCE(u.role, '')) IN ('admin', 'owner')
           OR lower(u.email) = 'admin@urbannest.com')
      AND lower(COALESCE(u.status, 'active')) = 'active'
  );
$$;
REVOKE ALL ON FUNCTION public.is_urbannest_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_urbannest_admin() TO authenticated;

CREATE OR REPLACE FUNCTION public.is_urbannest_manager()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.users u
    WHERE (
      (u.auth_user_id IS NOT NULL AND u.auth_user_id = auth.uid())
      OR (auth.uid() IS NOT NULL AND u.auth_user_id = auth.uid())
      OR lower(COALESCE(u.email, '')) = lower(COALESCE(auth.jwt() ->> 'email', (SELECT email FROM auth.users WHERE id = auth.uid()), ''))
    )
      AND lower(regexp_replace(COALESCE(u.role, ''), '[\s-]+', '_', 'g')) = 'manager'
      AND lower(COALESCE(u.status, 'active')) = 'active'
  );
$$;
REVOKE ALL ON FUNCTION public.is_urbannest_manager() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_urbannest_manager() TO authenticated;

-- Manager/admin reporting reads through a narrow RPC without broadening table RLS.
CREATE OR REPLACE FUNCTION public.get_staff_dashboard_data()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF COALESCE(auth.jwt() ->> 'role', '') <> 'service_role'
     AND NOT (public.is_urbannest_admin() OR public.is_urbannest_manager()) THEN
    RETURN jsonb_build_object('success', false, 'message', 'Unauthorized');
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'orders', COALESCE((
      SELECT jsonb_agg(
        to_jsonb(o) || jsonb_build_object(
          'users', CASE WHEN u.id IS NULL THEN NULL ELSE jsonb_build_object(
            'id', u.id, 'name', u.name, 'email', u.email,
            'phone', u.phone, 'address', u.address
          ) END
        ) ORDER BY o.created_at DESC
      )
      FROM public.orders o
      LEFT JOIN public.users u ON u.id = o.user_id
    ), '[]'::jsonb),
    'members', COALESCE((
      SELECT jsonb_agg(to_jsonb(m) ORDER BY m.created_at DESC)
      FROM public.users m
      WHERE lower(regexp_replace(COALESCE(m.role, 'member'), '[\\s-]+', '_', 'g'))
        NOT IN ('admin', 'owner', 'manager', 'support_lead', 'staff')
    ), '[]'::jsonb),
    'order_items', COALESCE((
      SELECT jsonb_agg(
        to_jsonb(oi) || jsonb_build_object(
          'products', CASE WHEN p.id IS NULL THEN NULL ELSE jsonb_build_object(
            'name', p.name, 'category_id', p.category_id,
            'description', p.description,
            'categories', CASE WHEN c.id IS NULL THEN NULL ELSE jsonb_build_object('name', c.name) END
          ) END
        )
      )
      FROM public.order_items oi
      LEFT JOIN public.products p ON p.id = oi.product_id
      LEFT JOIN public.categories c ON c.id = p.category_id
    ), '[]'::jsonb)
  );
END;
$$;
REVOKE ALL ON FUNCTION public.get_staff_dashboard_data() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_staff_dashboard_data() TO authenticated, service_role;

DROP POLICY IF EXISTS users_manager_read_members ON public.users;
CREATE POLICY users_manager_read_members ON public.users FOR SELECT TO authenticated
  USING (
    lower(regexp_replace(COALESCE(role, 'member'), '[\s-]+', '_', 'g')) NOT IN ('admin', 'owner', 'manager', 'support_lead', 'staff')
    AND (public.is_urbannest_manager() OR public.is_urbannest_staff())
  );

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='products_public_read') THEN
    CREATE POLICY products_public_read ON storage.objects FOR SELECT
      USING (bucket_id = 'products');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='products_admin_insert') THEN
    CREATE POLICY products_admin_insert ON storage.objects FOR INSERT TO authenticated
      WITH CHECK (bucket_id = 'products' AND public.is_urbannest_admin());
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='products_admin_update') THEN
    CREATE POLICY products_admin_update ON storage.objects FOR UPDATE TO authenticated
      USING (bucket_id = 'products' AND public.is_urbannest_admin())
      WITH CHECK (bucket_id = 'products' AND public.is_urbannest_admin());
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='products_admin_delete') THEN
    CREATE POLICY products_admin_delete ON storage.objects FOR DELETE TO authenticated
      USING (bucket_id = 'products' AND public.is_urbannest_admin());
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='banners_public_read') THEN
    CREATE POLICY banners_public_read ON storage.objects FOR SELECT
      USING (bucket_id = 'banners');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='banners_admin_insert') THEN
    CREATE POLICY banners_admin_insert ON storage.objects FOR INSERT TO authenticated
      WITH CHECK (bucket_id = 'banners' AND public.is_urbannest_admin());
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='banners_admin_update') THEN
    CREATE POLICY banners_admin_update ON storage.objects FOR UPDATE TO authenticated
      USING (bucket_id = 'banners' AND public.is_urbannest_admin())
      WITH CHECK (bucket_id = 'banners' AND public.is_urbannest_admin());
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='banners_admin_delete') THEN
    CREATE POLICY banners_admin_delete ON storage.objects FOR DELETE TO authenticated
      USING (bucket_id = 'banners' AND public.is_urbannest_admin());
  END IF;
END $$;

-- Saved addresses are private to their signed-in owner.
ALTER TABLE public.addresses ENABLE ROW LEVEL SECURITY;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='addresses' AND policyname='addresses_owner_select') THEN
    CREATE POLICY addresses_owner_select ON public.addresses FOR SELECT TO authenticated
      USING (auth.uid() = user_id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='addresses' AND policyname='addresses_owner_insert') THEN
    CREATE POLICY addresses_owner_insert ON public.addresses FOR INSERT TO authenticated
      WITH CHECK (auth.uid() = user_id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='addresses' AND policyname='addresses_owner_update') THEN
    CREATE POLICY addresses_owner_update ON public.addresses FOR UPDATE TO authenticated
      USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='addresses' AND policyname='addresses_owner_delete') THEN
    CREATE POLICY addresses_owner_delete ON public.addresses FOR DELETE TO authenticated
      USING (auth.uid() = user_id);
  END IF;
END $$;

NOTIFY pgrst, 'reload schema';
COMMIT;
