-- Atomically reserve catalog stock when a paid/purchase order item is inserted.
-- Gift items are excluded because claim_tier_gift already decrements their stock.
CREATE OR REPLACE FUNCTION public.decrement_stock_for_order_item()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF COALESCE(NEW.is_gift, false) THEN
    RETURN NEW;
  END IF;

  IF NEW.product_id IS NULL OR COALESCE(NEW.quantity, 0) <= 0 THEN
    RAISE EXCEPTION 'Invalid product or quantity for order item';
  END IF;

  UPDATE public.products
  SET stock = stock - NEW.quantity
  WHERE id = NEW.product_id
    AND status = 'active'
    AND COALESCE(stock, 0) >= NEW.quantity;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'INSUFFICIENT_STOCK';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_decrement_product_stock_on_order_item
  ON public.order_items;
CREATE TRIGGER trg_decrement_product_stock_on_order_item
BEFORE INSERT ON public.order_items
FOR EACH ROW
EXECUTE FUNCTION public.decrement_stock_for_order_item();

NOTIFY pgrst, 'reload schema';
