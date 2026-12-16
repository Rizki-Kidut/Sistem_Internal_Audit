-- Read-only schema contract checks for P1B. Run after applying local migrations to
-- an isolated local Supabase database. This script does not mutate the database.
DO $$
DECLARE v_count integer;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='checklist_bank_items' AND column_name='proses_id'
  ) THEN RAISE EXCEPTION 'Missing checklist_bank_items.proses_id'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid=c.conrelid
    WHERE t.relname='checklist_bank_items' AND c.conname='checklist_bank_items_proses_id_fkey'
      AND pg_get_constraintdef(c.oid) LIKE '%ON DELETE RESTRICT%'
  ) THEN RAISE EXCEPTION 'System bank process FK must use ON DELETE RESTRICT'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname='checklist_bank_items_kelompok_ipo_check'
      AND pg_get_constraintdef(oid) LIKE '%Pertanyaan Umum%'
  ) THEN RAISE EXCEPTION 'System bank must allow Pertanyaan Umum'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns WHERE table_schema='public'
      AND table_name='checklist_manufaktur_items' AND column_name='item_pemeriksaan_snapshot'
  ) THEN RAISE EXCEPTION 'Missing manufacturing audit snapshot columns'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger WHERE tgname='trg_capture_manufacturing_item_snapshot' AND NOT tgisinternal
  ) THEN RAISE EXCEPTION 'Missing manufacturing snapshot capture trigger'; END IF;
  SELECT count(*) INTO v_count FROM information_schema.tables WHERE table_schema='public'
    AND table_name IN ('checklist_produk_bank_templates','checklist_produk_bank_phases',
      'checklist_produk_bank_categories','checklist_produk_bank_items','checklist_produk_categories');
  IF v_count <> 5 THEN RAISE EXCEPTION 'Expected four Product Bank tables and an audit category snapshot table; found %',v_count; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc WHERE oid='public.create_product_checklist_from_template(uuid,uuid)'::regprocedure
      AND prosecdef=false AND 'search_path=pg_catalog, public'=ANY(proconfig)
  ) THEN RAISE EXCEPTION 'Product clone RPC must be SECURITY INVOKER with fixed search_path'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc WHERE oid='public.create_manufacturing_checklist_from_row(uuid)'::regprocedure
      AND prosecdef=false AND 'search_path=pg_catalog, public'=ANY(proconfig)
  ) THEN RAISE EXCEPTION 'Manufacturing initializer must be SECURITY INVOKER with fixed search_path'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='checklist_produk_bank_templates'
      AND policyname='checklist_produk_bank_templates_admin_insert'
  ) THEN RAISE EXCEPTION 'Missing Admin-only Product Bank insert policy'; END IF;
  IF EXISTS (
    SELECT 1 FROM pg_policies WHERE schemaname='public'
      AND tablename IN ('checklist_produk_bank_templates','checklist_produk_bank_phases','checklist_produk_bank_categories','checklist_produk_bank_items')
      AND 'anon'=ANY(roles) AND cmd IN ('INSERT','UPDATE','DELETE','ALL')
  ) THEN RAISE EXCEPTION 'Product Bank must not expose anon writes'; END IF;
END $$;
