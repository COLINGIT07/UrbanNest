-- Atomic RPC for updating order status from admin/manager/support_lead tools.
-- Matches ApiService.updateOrderStatus RPC call:
--   _client.rpc('update_order_status', params: {
--     'p_order_id': orderId,
--     'p_new_status': cleanNew,
--     'p_changed_by': 'admin',
--   })

CREATE OR REPLACE FUNCTION public.update_order_status(
  p_order_id bigint,
  p_new_status text,
  p_changed_by text DEFAULT 'admin'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.orders%ROWTYPE;
  v_old_status text;
  v_new_status text;
  v_changed_by text;
  v_is_authorized boolean := false;
BEGIN
  IF COALESCE(auth.jwt() ->> 'role', '') = 'service_role' THEN
    v_is_authorized := true;
  ELSE
    SELECT EXISTS (
      SELECT 1
      FROM public.users u
      WHERE (
        u.auth_user_id = auth.uid()
        OR lower(COALESCE(u.email, '')) = lower(COALESCE(auth.jwt() ->> 'email', ''))
      )
        AND lower(COALESCE(u.status, 'active')) = 'active'
        AND (
          lower(regexp_replace(COALESCE(u.role, ''), '[\s-]+', '_', 'g')) IN ('admin', 'owner', 'manager', 'support_lead')
          OR lower(COALESCE(u.email, '')) = 'admin@urbannest.com'
        )
    ) INTO v_is_authorized;
  END IF;

  IF NOT v_is_authorized THEN
    RETURN jsonb_build_object(
      'success', false,
      'message', 'You do not have permission to update order status'
    );
  END IF;

  v_new_status := lower(trim(COALESCE(p_new_status, '')));
  v_changed_by := COALESCE(NULLIF(trim(p_changed_by), ''), 'admin');

  IF v_new_status NOT IN ('pending', 'processing', 'shipped', 'delivered') THEN
    RETURN jsonb_build_object(
      'success', false,
      'message', 'Invalid order status: ' || v_new_status
    );
  END IF;

  SELECT * INTO v_order
  FROM public.orders
  WHERE id = p_order_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false,
      'message', 'Order not found'
    );
  END IF;

  v_old_status := lower(trim(COALESCE(v_order.status, 'pending')));

  IF v_old_status = v_new_status THEN
    RETURN jsonb_build_object(
      'success', false,
      'message', 'Status is already ' || upper(v_new_status)
    );
  END IF;

  IF v_old_status IN ('cancelled', 'delivered') THEN
    RETURN jsonb_build_object(
      'success', false,
      'message', 'Cannot update a ' || v_old_status || ' order'
    );
  END IF;

  UPDATE public.orders
  SET status = v_new_status,
      updated_at = now()
  WHERE id = p_order_id;

  INSERT INTO public.order_status_history (
    order_id,
    old_status,
    new_status,
    changed_by,
    created_at
  )
  VALUES (
    p_order_id,
    v_old_status,
    v_new_status,
    v_changed_by,
    now()
  );

  INSERT INTO public.order_tracking (
    order_id,
    status,
    description
  )
  VALUES (
    p_order_id,
    initcap(v_new_status),
    'Order status updated to ' || upper(v_new_status) || ' by ' || v_changed_by || '.'
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Order status updated to ' || upper(v_new_status)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.update_order_status(bigint, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_order_status(bigint, text, text) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';
