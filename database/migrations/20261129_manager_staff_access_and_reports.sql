-- Fixes Manager/Staff visibility of members, orders, order items, messages, and report summaries.

BEGIN;

CREATE OR REPLACE FUNCTION public.is_urbannest_admin()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.users u
    WHERE (
      (u.auth_user_id IS NOT NULL AND u.auth_user_id = auth.uid())
      OR (auth.uid() IS NOT NULL AND u.auth_user_id = auth.uid())
      OR lower(COALESCE(u.email, '')) = lower(COALESCE(auth.jwt() ->> 'email', (SELECT email FROM auth.users WHERE id = auth.uid()), ''))
    )
      AND (
        lower(regexp_replace(COALESCE(u.role, ''), '[\s-]+', '_', 'g')) IN ('admin', 'owner')
        OR lower(COALESCE(u.email, '')) = 'admin@urbannest.com'
      )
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

CREATE OR REPLACE FUNCTION public.is_urbannest_staff()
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
      AND (
        lower(regexp_replace(COALESCE(u.role, ''), '[\s-]+', '_', 'g')) IN ('admin', 'owner', 'manager', 'support_lead', 'staff')
        OR lower(COALESCE(u.email, '')) = 'admin@urbannest.com'
      )
      AND lower(COALESCE(u.status, 'active')) = 'active'
  );
$$;
REVOKE ALL ON FUNCTION public.is_urbannest_staff() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_urbannest_staff() TO authenticated;

-- Staff/Manager RLS policies
DROP POLICY IF EXISTS users_manager_read_members ON public.users;
CREATE POLICY users_manager_read_members ON public.users FOR SELECT TO authenticated
  USING (
    lower(regexp_replace(COALESCE(role, 'member'), '[\s-]+', '_', 'g')) NOT IN ('admin', 'owner', 'manager', 'support_lead', 'staff')
    AND public.is_urbannest_staff()
  );

DROP POLICY IF EXISTS orders_owner_read ON public.orders;
CREATE POLICY orders_owner_read ON public.orders FOR SELECT TO authenticated
  USING (user_id = public.urbannest_current_profile_id() OR public.is_urbannest_staff());

DROP POLICY IF EXISTS orders_admin_write ON public.orders;
CREATE POLICY orders_admin_write ON public.orders FOR UPDATE TO authenticated
  USING (public.is_urbannest_admin() OR public.is_urbannest_manager())
  WITH CHECK (public.is_urbannest_admin() OR public.is_urbannest_manager());

DROP POLICY IF EXISTS order_items_owner_access ON public.order_items;
CREATE POLICY order_items_owner_access ON public.order_items FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.orders o
    WHERE o.id = order_id
      AND (o.user_id = public.urbannest_current_profile_id() OR public.is_urbannest_staff())
  ));

DROP POLICY IF EXISTS tracking_owner_access ON public.order_tracking;
CREATE POLICY tracking_owner_access ON public.order_tracking FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.orders o
    WHERE o.id = order_id
      AND (o.user_id = public.urbannest_current_profile_id() OR public.is_urbannest_staff())
  ));

DROP POLICY IF EXISTS tracking_admin_write ON public.order_tracking;
CREATE POLICY tracking_admin_write ON public.order_tracking FOR ALL TO authenticated
  USING (public.is_urbannest_admin() OR public.is_urbannest_manager())
  WITH CHECK (public.is_urbannest_admin() OR public.is_urbannest_manager());

DROP POLICY IF EXISTS order_history_owner_read ON public.order_status_history;
CREATE POLICY order_history_owner_read ON public.order_status_history FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.orders o
    WHERE o.id = order_id
      AND (o.user_id = public.urbannest_current_profile_id() OR public.is_urbannest_staff())
  ));

DROP POLICY IF EXISTS order_history_admin_write ON public.order_status_history;
CREATE POLICY order_history_admin_write ON public.order_status_history FOR ALL TO authenticated
  USING (public.is_urbannest_admin() OR public.is_urbannest_manager())
  WITH CHECK (public.is_urbannest_admin() OR public.is_urbannest_manager());

DROP POLICY IF EXISTS rewards_owner_read ON public.claimed_rewards;
DROP POLICY IF EXISTS rewards_admin_write ON public.claimed_rewards;
DROP POLICY IF EXISTS rewards_owner_access ON public.claimed_rewards;
CREATE POLICY rewards_owner_access ON public.claimed_rewards FOR ALL TO authenticated
  USING (user_id = public.urbannest_current_profile_id() OR public.is_urbannest_staff())
  WITH CHECK (user_id = public.urbannest_current_profile_id() OR public.is_urbannest_staff());

DROP POLICY IF EXISTS messages_owner_access ON public.messages;
CREATE POLICY messages_owner_access ON public.messages FOR SELECT TO authenticated
  USING (
    public.is_urbannest_staff()
    OR sender_id = public.urbannest_current_profile_id()
    OR receiver_id = public.urbannest_current_profile_id()
    OR thread_user_id = public.urbannest_current_profile_id()
  );

DROP POLICY IF EXISTS messages_owner_insert ON public.messages;
CREATE POLICY messages_owner_insert ON public.messages FOR INSERT TO authenticated
  WITH CHECK (public.is_urbannest_staff() OR sender_id = public.urbannest_current_profile_id());

DROP POLICY IF EXISTS messages_owner_update ON public.messages;
CREATE POLICY messages_owner_update ON public.messages FOR UPDATE TO authenticated
  USING (
    public.is_urbannest_staff()
    OR sender_id = public.urbannest_current_profile_id()
    OR receiver_id = public.urbannest_current_profile_id()
    OR thread_user_id = public.urbannest_current_profile_id()
  )
  WITH CHECK (
    public.is_urbannest_staff()
    OR sender_id = public.urbannest_current_profile_id()
    OR receiver_id = public.urbannest_current_profile_id()
    OR thread_user_id = public.urbannest_current_profile_id()
  );

DROP POLICY IF EXISTS notifications_admin_insert ON public.notifications;
CREATE POLICY notifications_admin_insert ON public.notifications FOR INSERT TO authenticated
  WITH CHECK (public.is_urbannest_admin() OR public.is_urbannest_manager());

DROP POLICY IF EXISTS wallet_owner_read ON public.wallet_transactions;
CREATE POLICY wallet_owner_read ON public.wallet_transactions FOR SELECT TO authenticated
  USING (
    user_id = public.urbannest_current_profile_id()
    OR public.is_urbannest_admin()
    OR public.is_urbannest_manager()
  );

-- Unified staff dashboard RPC (orders, members, order_items)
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
            'id', u.id,
            'name', u.name,
            'email', u.email,
            'phone', u.phone,
            'address', u.address
          ) END
        )
        ORDER BY o.created_at DESC
      )
      FROM public.orders o
      LEFT JOIN public.users u ON u.id = o.user_id
    ), '[]'::jsonb),
    'members', COALESCE((
      SELECT jsonb_agg(to_jsonb(m) ORDER BY m.created_at DESC)
      FROM public.users m
      WHERE lower(regexp_replace(COALESCE(m.role, 'member'), '[\s-]+', '_', 'g')) NOT IN ('admin', 'owner', 'manager', 'support_lead', 'staff')
    ), '[]'::jsonb),
    'order_items', COALESCE((
      SELECT jsonb_agg(
        to_jsonb(oi) || jsonb_build_object(
          'products', CASE WHEN p.id IS NULL THEN NULL ELSE jsonb_build_object(
            'name', p.name,
            'category_id', p.category_id,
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

-- Analytics summary RPC used by Admin Web Reports & Analytics
CREATE OR REPLACE FUNCTION public.get_analytics_report(p_days int DEFAULT 30)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_days int := GREATEST(1, COALESCE(p_days, 30));
  v_start timestamptz := CASE WHEN v_days >= 3650 THEN '1970-01-01 00:00:00+00'::timestamptz ELSE now() - make_interval(days => v_days) END;
  v_prev_start timestamptz := CASE WHEN v_days >= 3650 THEN '1970-01-01 00:00:00+00'::timestamptz ELSE now() - make_interval(days => v_days * 2) END;
  v_net_sales numeric := 0;
  v_total_orders int := 0;
  v_avg_order_value numeric := 0;
  v_cancelled_count int := 0;
  v_cancelled_amount numeric := 0;
  v_prev_sales numeric := 0;
  v_prev_orders int := 0;
  v_sales_change_pct numeric := NULL;
  v_orders_change_pct numeric := NULL;
  v_series jsonb := '[]'::jsonb;
  v_top_products jsonb := '[]'::jsonb;
BEGIN
  IF COALESCE(auth.jwt() ->> 'role', '') <> 'service_role'
     AND NOT (public.is_urbannest_admin() OR public.is_urbannest_manager()) THEN
    RETURN jsonb_build_object('success', false, 'message', 'Unauthorized');
  END IF;

  SELECT
    COALESCE(SUM(CASE WHEN lower(COALESCE(status, '')) <> 'cancelled' AND lower(COALESCE(payment_status, '')) <> 'refunded' THEN COALESCE(total_amount, 0) ELSE 0 END), 0),
    COUNT(*) FILTER (WHERE lower(COALESCE(status, '')) <> 'cancelled' AND lower(COALESCE(payment_status, '')) <> 'refunded'),
    COUNT(*) FILTER (WHERE lower(COALESCE(status, '')) = 'cancelled' OR lower(COALESCE(payment_status, '')) = 'refunded'),
    COALESCE(SUM(CASE WHEN lower(COALESCE(status, '')) = 'cancelled' OR lower(COALESCE(payment_status, '')) = 'refunded' THEN COALESCE(total_amount, 0) ELSE 0 END), 0)
  INTO v_net_sales, v_total_orders, v_cancelled_count, v_cancelled_amount
  FROM public.orders
  WHERE (v_days >= 3650 OR created_at >= v_start);

  IF v_total_orders > 0 THEN
    v_avg_order_value := ROUND(v_net_sales / v_total_orders, 2);
  END IF;

  IF v_days < 3650 THEN
    SELECT
      COALESCE(SUM(COALESCE(total_amount, 0)), 0),
      COUNT(*)
    INTO v_prev_sales, v_prev_orders
    FROM public.orders
    WHERE created_at >= v_prev_start
      AND created_at < v_start
      AND lower(COALESCE(status, '')) <> 'cancelled'
      AND lower(COALESCE(payment_status, '')) <> 'refunded';

    IF v_prev_sales > 0 THEN
      v_sales_change_pct := ROUND(((v_net_sales - v_prev_sales) / v_prev_sales) * 100, 1);
    END IF;
    IF v_prev_orders > 0 THEN
      v_orders_change_pct := ROUND(((v_total_orders - v_prev_orders)::numeric / v_prev_orders) * 100, 1);
    END IF;
  END IF;

  SELECT COALESCE(jsonb_agg(row_to_json(t) ORDER BY t.day), '[]'::jsonb)
  INTO v_series
  FROM (
    SELECT
      to_char(date_trunc('day', created_at), 'YYYY-MM-DD') AS day,
      COALESCE(SUM(COALESCE(total_amount, 0)), 0) AS net_sales,
      COUNT(*) AS orders
    FROM public.orders
    WHERE (v_days >= 3650 OR created_at >= v_start)
      AND lower(COALESCE(status, '')) <> 'cancelled'
      AND lower(COALESCE(payment_status, '')) <> 'refunded'
    GROUP BY date_trunc('day', created_at)
  ) t;

  SELECT COALESCE(jsonb_agg(row_to_json(tp)), '[]'::jsonb)
  INTO v_top_products
  FROM (
    SELECT
      COALESCE(NULLIF(trim(oi.name), ''), p.name, 'Product') AS name,
      COALESCE(SUM(COALESCE(oi.quantity, 1)), 0) AS qty,
      COALESCE(SUM(COALESCE(oi.quantity, 1) * COALESCE(oi.price, 0)), 0) AS revenue
    FROM public.order_items oi
    JOIN public.orders o ON o.id = oi.order_id
    LEFT JOIN public.products p ON p.id = oi.product_id
    WHERE (v_days >= 3650 OR o.created_at >= v_start)
      AND lower(COALESCE(o.status, '')) <> 'cancelled'
      AND lower(COALESCE(o.payment_status, '')) <> 'refunded'
    GROUP BY COALESCE(NULLIF(trim(oi.name), ''), p.name, 'Product')
    ORDER BY revenue DESC
    LIMIT 10
  ) tp;

  RETURN jsonb_build_object(
    'success', true,
    'net_sales', v_net_sales,
    'total_orders', v_total_orders,
    'avg_order_value', v_avg_order_value,
    'cancelled_count', v_cancelled_count,
    'cancelled_amount', v_cancelled_amount,
    'sales_change_pct', v_sales_change_pct,
    'orders_change_pct', v_orders_change_pct,
    'series', v_series,
    'top_products', v_top_products
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_analytics_report(int) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_analytics_report(int) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';

COMMIT;
