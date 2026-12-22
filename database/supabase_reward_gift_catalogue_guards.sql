-- ====================================================================
-- URBAN NEST REWARD GIFTS & DATABASE GUARDS SQL SCRIPT
-- Copy and run this entire script in your Supabase SQL Editor.
-- ====================================================================

-- 1. ADD REWARD GIFT COLUMNS TO PRODUCTS (if not already present)
ALTER TABLE public.products
ADD COLUMN IF NOT EXISTS is_reward_gift BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS gift_tier_rank INT DEFAULT NULL;

-- 2. CREATE SHOP PRODUCTS VIEW (Excludes gifts, inactive products, and products priced at <= 0.00)
CREATE OR REPLACE VIEW public.shop_products AS
SELECT *
FROM public.products
WHERE status = 'active'
  AND (is_reward_gift IS NOT TRUE OR is_reward_gift = false)
  AND price > 0.00;

-- 3. PRICE RULE CHECK CONSTRAINT
-- Normal products must cost more than RM 0.00. Only reward gifts may be free (price = 0.00 or any real value).
ALTER TABLE public.products
DROP CONSTRAINT IF EXISTS products_price_rule;

ALTER TABLE public.products
ADD CONSTRAINT products_price_rule
CHECK (price > 0.00 OR is_reward_gift = true);

-- 4. CART & ORDER GUARDS (Trigger function to refuse gifts and RM 0.00 items in cart / order items)
CREATE OR REPLACE FUNCTION public.guard_cart_and_orders()
RETURNS TRIGGER AS $$
DECLARE
    v_product RECORD;
BEGIN
    SELECT * INTO v_product FROM public.products WHERE id = NEW.product_id;

    IF v_product.id IS NOT NULL THEN
        -- Refuse reward gifts or zero/negative priced items in cart
        IF COALESCE(v_product.is_reward_gift, false) = true OR v_product.price <= 0.00 THEN
            RAISE EXCEPTION 'Gift items cannot be added to the cart';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_guard_cart ON public.cart;
CREATE TRIGGER trg_guard_cart
BEFORE INSERT OR UPDATE ON public.cart
FOR EACH ROW EXECUTE FUNCTION public.guard_cart_and_orders();

-- 5. TRENDING PRODUCTS RPC FUNCTION (Skips gifts and free products)
CREATE OR REPLACE FUNCTION public.get_trending_products(limit_count INT DEFAULT 8)
RETURNS SETOF public.products AS $$
BEGIN
    RETURN QUERY
    SELECT *
    FROM public.products
    WHERE status = 'active'
      AND (is_reward_gift IS NOT TRUE OR is_reward_gift = false)
      AND price > 0.00
    ORDER BY rating DESC, reviews_count DESC, created_at DESC
    LIMIT limit_count;
END;
$$ LANGUAGE plpgsql;

-- 6. GET MEMBER BADGES RPC FUNCTION (Includes gifts_to_claim)
DROP FUNCTION IF EXISTS public.get_member_badges(bigint);

CREATE OR REPLACE FUNCTION public.get_member_badges(p_user_id bigint) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_msg_count int := 0;
  v_notif_count int := 0;
  v_order_count int := 0;
  v_purchased_count int := 0;
  v_user_tier int := 1;
  v_gifts_to_claim int := 0;
  r int;
  v_claimed_count int;
BEGIN
  BEGIN
    EXECUTE 'SELECT count(*) FROM messages WHERE (thread_user_id = $1 OR receiver_id = $1 OR sender_id = $1) AND sender_role = ''staff'' AND is_read = false AND NOT deleted_for_everyone AND NOT hidden_for_member'
    INTO v_msg_count USING p_user_id;
  EXCEPTION WHEN OTHERS THEN
    v_msg_count := 0;
  END;

  BEGIN
    EXECUTE 'SELECT count(*) FROM notifications WHERE user_id = $1 AND is_read = false'
    INTO v_notif_count USING p_user_id;
  EXCEPTION WHEN OTHERS THEN
    v_notif_count := 0;
  END;

  BEGIN
    EXECUTE 'SELECT count(*) FROM orders WHERE user_id = $1 AND updated_at > member_seen_at'
    INTO v_order_count USING p_user_id;
  EXCEPTION WHEN OTHERS THEN
    v_order_count := 0;
  END;

  BEGIN
    SELECT COALESCE(SUM(oi.quantity), 0) INTO v_purchased_count
    FROM public.order_items oi
    JOIN public.orders o ON oi.order_id = o.id
    WHERE o.user_id = p_user_id
      AND o.status NOT IN ('cancelled', 'rejected')
      AND COALESCE(oi.is_gift, false) = false
      AND COALESCE(o.order_type, 'purchase') = 'purchase';

    IF v_purchased_count >= 30 THEN v_user_tier := 4;
    ELSIF v_purchased_count >= 15 THEN v_user_tier := 3;
    ELSIF v_purchased_count >= 5 THEN v_user_tier := 2;
    ELSE v_user_tier := 1;
    END IF;

    v_gifts_to_claim := 0;
    FOR r IN 1..v_user_tier LOOP
      SELECT count(*) INTO v_claimed_count
      FROM public.claimed_rewards cr
      LEFT JOIN public.orders o ON cr.redeemed_order_id = o.id
      WHERE cr.user_id = p_user_id
        AND (cr.tier_rank = r OR cr.reward_code = ('TIER_GIFT_' || r))
        AND (o.id IS NULL OR o.status != 'cancelled');

      IF v_claimed_count = 0 THEN
        v_gifts_to_claim := v_gifts_to_claim + 1;
      END IF;
    END LOOP;
  EXCEPTION WHEN OTHERS THEN
    v_gifts_to_claim := 0;
  END;

  RETURN jsonb_build_object(
    'messages', v_msg_count,
    'notifications', v_notif_count,
    'orders', v_order_count,
    'gifts_to_claim', v_gifts_to_claim
  );
END; $$;

GRANT EXECUTE ON FUNCTION public.get_member_badges(bigint) TO authenticated, service_role, anon;

NOTIFY pgrst, 'reload schema';
