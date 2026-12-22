-- Create member profiles from trusted Supabase Auth sign-ups.
-- This keeps the users table private; members do not need a broad anon INSERT policy.
BEGIN;

ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS auth_user_id uuid;

CREATE UNIQUE INDEX IF NOT EXISTS users_auth_user_id_unique
  ON public.users(auth_user_id) WHERE auth_user_id IS NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.users'::regclass
      AND conname = 'users_auth_user_id_fkey'
  ) THEN
    ALTER TABLE public.users
      ADD CONSTRAINT users_auth_user_id_fkey
      FOREIGN KEY (auth_user_id) REFERENCES auth.users(id)
      ON DELETE SET NULL NOT VALID;
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.create_member_profile_after_signup()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_name text;
  v_phone text;
  v_dob date;
BEGIN
  IF NEW.email IS NULL THEN
    RETURN NEW;
  END IF;

  v_name := NULLIF(btrim(NEW.raw_user_meta_data ->> 'name'), '');
  IF v_name IS NULL THEN
    v_name := split_part(NEW.email, '@', 1);
  END IF;

  v_phone := NULLIF(btrim(NEW.raw_user_meta_data ->> 'phone'), '');

  BEGIN
    v_dob := NULLIF(NEW.raw_user_meta_data ->> 'dob', '')::date;
  EXCEPTION WHEN invalid_text_representation THEN
    v_dob := NULL;
  END;

  INSERT INTO public.users (name, email, phone, dob, role, status, auth_user_id)
  VALUES (v_name, lower(NEW.email), v_phone, v_dob, 'member', 'active', NEW.id)
  ON CONFLICT (email) DO UPDATE
    SET auth_user_id = COALESCE(public.users.auth_user_id, EXCLUDED.auth_user_id),
        phone = COALESCE(public.users.phone, EXCLUDED.phone),
        dob = COALESCE(public.users.dob, EXCLUDED.dob)
    WHERE public.users.auth_user_id IS NULL
       OR public.users.auth_user_id = EXCLUDED.auth_user_id;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.create_member_profile_after_signup() FROM PUBLIC;

DROP TRIGGER IF EXISTS on_auth_user_created_create_profile ON auth.users;
CREATE TRIGGER on_auth_user_created_create_profile
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.create_member_profile_after_signup();

NOTIFY pgrst, 'reload schema';
COMMIT;
