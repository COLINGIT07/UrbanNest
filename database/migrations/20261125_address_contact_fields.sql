ALTER TABLE public.addresses
  ADD COLUMN IF NOT EXISTS recipient_name TEXT,
  ADD COLUMN IF NOT EXISTS phone TEXT,
  ADD COLUMN IF NOT EXISTS city TEXT,
  ADD COLUMN IF NOT EXISTS state TEXT;

-- Make the new fields immediately available through the Supabase REST API.
NOTIFY pgrst, 'reload schema';
