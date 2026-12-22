-- Preserve the product details that were true when an order was placed.
ALTER TABLE public.order_items
  ADD COLUMN IF NOT EXISTS name TEXT,
  ADD COLUMN IF NOT EXISTS image TEXT,
  ADD COLUMN IF NOT EXISTS specification TEXT;

-- Backfill existing rows where the related product still exists.
UPDATE public.order_items AS oi
SET name = COALESCE(oi.name, p.name),
    image = COALESCE(oi.image, p.image),
    specification = COALESCE(oi.specification, oi.color)
FROM public.products AS p
WHERE p.id = oi.product_id
  AND (oi.name IS NULL OR oi.image IS NULL OR oi.specification IS NULL);
