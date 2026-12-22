-- Claims a member voucher through a narrowly scoped RPC so the database validates
-- the caller's profile and performs the insert without exposing broad table writes.
CREATE OR REPLACE FUNCTION public.claim_reward_voucher(
  p_user_id bigint,
  p_reward_code text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_profile_id bigint;
  v_purchased_count integer := 0;
  v_required_count integer;
BEGIN
  IF auth.uid() IS NULL OR p_user_id IS NULL OR p_user_id <= 0
     OR p_reward_code IS NULL OR btrim(p_reward_code) = '' THEN
    RETURN jsonb_build_object('success', false, 'message', 'Invalid claim request.');
  END IF;

  v_profile_id := public.urbannest_current_profile_id();
  IF v_profile_id IS NULL OR v_profile_id <> p_user_id THEN
    RETURN jsonb_build_object('success', false, 'message', 'Unauthorized reward claim.');
  END IF;

  v_required_count := CASE p_reward_code
    WHEN 'SEEKER10' THEN 0
    WHEN 'EXPLORER20' THEN 5
    WHEN 'SHIPFREE' THEN 5
    WHEN 'PIONEER50' THEN 15
    WHEN 'PIONEERSHIP' THEN 15
    WHEN 'MASTER80' THEN 30
    WHEN 'MASTER100' THEN 30
    ELSE -1
  END;
  IF v_required_count < 0 THEN
    RETURN jsonb_build_object('success', false, 'message', 'Unknown reward code.');
  END IF;

  SELECT COALESCE(SUM(oi.quantity), 0)::integer
  INTO v_purchased_count
  FROM public.order_items oi
  JOIN public.orders o ON o.id = oi.order_id
  WHERE o.user_id = v_profile_id
    AND o.status NOT IN ('cancelled', 'rejected')
    AND COALESCE(oi.is_gift, false) = false
    AND COALESCE(o.order_type, 'purchase') = 'purchase';

  IF v_purchased_count < v_required_count THEN
    RETURN jsonb_build_object('success', false, 'message', 'Tier requirement not reached yet.');
  END IF;

  PERFORM 1 FROM public.users WHERE id = v_profile_id FOR UPDATE;
  IF EXISTS (
    SELECT 1 FROM public.claimed_rewards
    WHERE user_id = v_profile_id AND reward_code = p_reward_code
  ) THEN
    RETURN jsonb_build_object('success', true, 'message', 'Already claimed');
  END IF;

  INSERT INTO public.claimed_rewards (user_id, reward_code)
  VALUES (v_profile_id, p_reward_code);

  RETURN jsonb_build_object('success', true, 'message', 'Reward claimed');
END;
$$;

REVOKE ALL ON FUNCTION public.claim_reward_voucher(bigint, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.claim_reward_voucher(bigint, text) TO authenticated;

NOTIFY pgrst, 'reload schema';
