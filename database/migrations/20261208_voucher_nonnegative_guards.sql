-- Defense in depth: reject negative voucher values and minimum spends in Supabase.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.vouchers'::regclass
      AND conname = 'vouchers_value_nonnegative'
  ) THEN
    ALTER TABLE public.vouchers
      ADD CONSTRAINT vouchers_value_nonnegative
      CHECK (
        value IS NULL
        OR value !~ '(^|[^0-9])-([0-9]+([.][0-9]*)?|[.][0-9]+)'
      ) NOT VALID;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.vouchers'::regclass
      AND conname = 'vouchers_min_spend_nonnegative'
  ) THEN
    ALTER TABLE public.vouchers
      ADD CONSTRAINT vouchers_min_spend_nonnegative
      CHECK (
        min_spend IS NULL
        OR min_spend !~ '(^|[^0-9])-([0-9]+([.][0-9]*)?|[.][0-9]+)'
      ) NOT VALID;
  END IF;
END;
$$;

NOTIFY pgrst, 'reload schema';
