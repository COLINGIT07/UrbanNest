-- Safe additive repair for the UrbanNest member list.
-- Run this in Supabase SQL Editor on the NEW project.
-- It does not drop tables or change existing roles.

BEGIN;

ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS auth_user_id uuid;

-- Restore app profiles for authenticated accounts that have no public.users row.
-- New profiles default to member; the known store owner remains admin.
INSERT INTO public.users (name, email, role, status, auth_user_id)
SELECT
  COALESCE(
    NULLIF(BTRIM(au.raw_user_meta_data ->> 'full_name'), ''),
    NULLIF(BTRIM(au.raw_user_meta_data ->> 'name'), ''),
    split_part(au.email, '@', 1)
  ),
  lower(au.email),
  CASE WHEN lower(au.email) = 'admin@urbannest.com' THEN 'admin' ELSE 'member' END,
  'active',
  au.id
FROM auth.users au
WHERE au.email IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM public.users u WHERE lower(u.email) = lower(au.email)
  )
ON CONFLICT (email) DO NOTHING;

-- Link existing app profiles to their Supabase Auth identities.
UPDATE public.users u
SET auth_user_id = au.id
FROM auth.users au
WHERE u.auth_user_id IS NULL
  AND lower(u.email) = lower(au.email);

CREATE UNIQUE INDEX IF NOT EXISTS users_auth_user_id_unique
  ON public.users(auth_user_id) WHERE auth_user_id IS NOT NULL;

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

GRANT SELECT ON public.users TO authenticated;
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- Managers can read member profiles for the members list/count only.
-- The policy grants no INSERT, UPDATE, or DELETE access to member rows.
DROP POLICY IF EXISTS users_manager_read_members ON public.users;
CREATE POLICY users_manager_read_members
ON public.users
FOR SELECT
TO authenticated
USING (
  lower(regexp_replace(COALESCE(role, 'member'), '[\s-]+', '_', 'g')) NOT IN ('admin', 'owner', 'manager', 'support_lead', 'staff')
  AND (public.is_urbannest_manager() OR public.is_urbannest_staff())
);

NOTIFY pgrst, 'reload schema';
COMMIT;
