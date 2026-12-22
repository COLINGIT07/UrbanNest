-- Atomic RPC for cancelling an order, restoring product stock, and handling wallet/gift refunds.
-- Matches ApiService.cancelOrderAndRefund RPC call:
--   _client.rpc('cancel_order_and_restore_stock', params: {'p_order_id': orderId})

CREATE OR REPLACE FUNCTION public.cancel_order_and_restore_stock(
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
  v_old_status text;
  v_payment_status text;
  v_new_payment_status text;
  v_final_payment_status text;
  v_changed_by text := 'member';
  v_is_staff boolean := false;
  v_item record;
BEGIN
  SELECT * INTO v_order
  FROM public.orders
  WHERE id = p_order_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'message', 'Order not found');
  END IF;

  IF COALESCE(auth.jwt() ->> 'role', '') = 'service_role' THEN
    v_is_staff := true;
    v_changed_by := 'admin';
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

    IF v_caller_id IS NULL THEN
      RETURN jsonb_build_object('success', false, 'message', 'Unauthorized');
    END IF;

    IF v_caller_role IN ('admin', 'owner', 'manager')
       OR EXISTS (
         SELECT 1 FROM public.users u
         WHERE u.id = v_caller_id AND lower(COALESCE(u.email, '')) = 'admin@urbannest.com'
       ) THEN
      v_is_staff := true;
      v_changed_by := 'admin';
    ELSIF v_order.user_id <> v_caller_id THEN
      RETURN jsonb_build_object('success', false, 'message', 'You do not have permission to cancel this order');
    END IF;
  END IF;

  v_old_status := lower(trim(COALESCE(v_order.status, 'pending')));
  IF v_old_status = 'cancelled' THEN
    RETURN jsonb_build_object('success', false, 'message', 'Order is already cancelled');
  END IF;
  IF v_old_status = 'delivered' THEN
    RETURN jsonb_build_object('success', false, 'message', 'Delivered orders cannot be cancelled');
  END IF;
  IF NOT v_is_staff AND v_old_status NOT IN ('pending', 'processing') THEN
    RETURN jsonb_build_object('success', false, 'message', 'Only pending or processing orders can be cancelled');
  END IF;

  FOR v_item IN
    SELECT product_id, COALESCE(quantity, 0) AS qty
    FROM public.order_items
    WHERE order_id = p_order_id
  LOOP
    IF v_item.product_id IS NOT NULL AND v_item.qty > 0 THEN
      UPDATE public.products
      SET stock = COALESCE(stock, 0) + v_item.qty
      WHERE id = v_item.product_id;
    END IF;
  END LOOP;

  v_payment_status := lower(trim(COALESCE(v_order.payment_status, 'paid')));

  IF lower(COALESCE(v_order.order_type, '')) = 'gift' OR v_payment_status = 'free' THEN
    DELETE FROM public.claimed_rewards
    WHERE redeemed_order_id = p_order_id;

    UPDATE public.orders
    SET status = 'cancelled',
        payment_status = 'free',
        updated_at = now()
    WHERE id = p_order_id;

    INSERT INTO public.order_status_history (order_id, old_status, new_status, changed_by, created_at)
    VALUES (p_order_id, v_old_status, 'cancelled', v_changed_by, now());

    INSERT INTO public.order_tracking (order_id, status, description)
    VALUES (p_order_id, 'Cancelled', 'Gift order cancelled. Stock restored and claim freed.');

    RETURN jsonb_build_object(
      'success', true,
      'message', 'Your gift order was cancelled. You can claim it again.',
      'payment_status', 'free'
    );
  END IF;

  v_new_payment_status := CASE
    WHEN v_payment_status = 'paid' THEN 'refund_required'
    ELSE v_payment_status
  END;

  UPDATE public.orders
  SET status = 'cancelled',
      payment_status = v_new_payment_status,
      updated_at = now()
  WHERE id = p_order_id;

  -- trg_auto_refund_wallet may have updated payment_status to 'refunded' for Wallet payments
  SELECT lower(COALESCE(payment_status, v_new_payment_status))
  INTO v_final_payment_status
  FROM public.orders
  WHERE id = p_order_id;

  INSERT INTO public.order_status_history (order_id, old_status, new_status, changed_by, created_at)
  VALUES (p_order_id, v_old_status, 'cancelled', v_changed_by, now());

  INSERT INTO public.order_tracking (order_id, status, description)
  VALUES (
    p_order_id,
    'Cancelled',
    'Order cancelled by ' || v_changed_by || '. Stock restored automatically.'
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Order #' || COALESCE(v_order.order_number, p_order_id::text) || ' cancelled and stock restored successfully.',
    'payment_status', v_final_payment_status
  );
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_order_and_restore_stock(bigint) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.cancel_order_and_restore_stock(bigint) TO authenticated, service_role;

NOTIFY pgrst, 'reload schema';
