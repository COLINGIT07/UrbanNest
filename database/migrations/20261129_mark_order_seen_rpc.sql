-- Allows a member (or staff) to mark an order as seen without opening broad UPDATE RLS on orders.
-- Sets member_seen_at to at least updated_at using server time so clock skew cannot leave red dots stuck.

CREATE OR REPLACE FUNCTION public.mark_order_seen(
  p_order_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_order public.orders%ROWTYPE;
  v_caller_id bigint;
  v_caller_role text;
  v_is_authorized boolean := false;
  v_seen_at timestamptz;
BEGIN
  SELECT * INTO v_order
  FROM public.orders
  WHERE id = p_order_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'message', 'Order not found');
  END IF;

  IF COALESCE(auth.jwt() ->> 'role', '') = 'service_role' THEN
    v_is_authorized := true;
  ELSE
    SELECT u.id, lower(regexp_replace(COALESCE(u.role, ''), '[\s-]+', '_', 'g'))
    INTO v_caller_id, v_caller_role
    FROM public.users u
    WHERE (
      u.auth_user_id = auth.uid()
      OR lower(COALESCE(u.email, '')) = lower(COALESCE(auth.jwt() ->> 'email', ''))
    )
      AND lower(COALESCE(u.status, 'active')) = 'active'
    LIMIT 1;

    IF v_caller_id IS NOT NULL AND (
      v_order.user_id = v_caller_id
      OR v_caller_role IN ('admin', 'owner', 'manager', 'support_lead')
      OR EXISTS (
        SELECT 1 FROM public.users u
        WHERE u.id = v_caller_id AND lower(COALESCE(u.email, '')) = 'admin@urbannest.com'
      )
    ) THEN
      v_is_authorized := true;
    END IF;
  END IF;

  IF NOT v_is_authorized THEN
    RETURN jsonb_build_object('success', false, 'message', 'Unauthorized');
  END IF;

  v_seen_at := GREATEST(now(), COALESCE(v_order.updated_at, v_order.created_at, now()));

  UPDATE public.orders
  SET member_seen_at = v_seen_at
  WHERE id = p_order_id;

  RETURN jsonb_build_object(
    'success', true,
    'member_seen_at', v_seen_at
  );
END;
$$;

REVOKE ALL ON FUNCTION public.mark_order_seen(bigint) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.mark_order_seen(bigint) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';
