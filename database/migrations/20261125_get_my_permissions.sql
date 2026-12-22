-- Matches PermissionsProvider.rpc('get_my_permissions', {'p_user_id': userId}).
-- The JWT email check prevents a client from querying another member's role.
CREATE OR REPLACE FUNCTION public.get_my_permissions(p_user_id BIGINT)
RETURNS JSONB
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'role', u.role,
    'status', u.status,
    'permissions', '[]'::jsonb
  )
  FROM public.users AS u
  WHERE u.id = p_user_id
    AND lower(u.email) = lower(auth.jwt() ->> 'email');
$$;

REVOKE ALL ON FUNCTION public.get_my_permissions(BIGINT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_my_permissions(BIGINT) TO authenticated;
