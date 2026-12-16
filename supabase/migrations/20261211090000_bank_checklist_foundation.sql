-- P1B Bank Checklist foundation. Additive only; not applied to hosted databases.

-- System bank: attach master process by exact unique name only.
ALTER TABLE public.checklist_bank_items ADD COLUMN IF NOT EXISTS proses_id uuid;
ALTER TABLE public.checklist_bank_items ADD COLUMN IF NOT EXISTS urutan_tampil integer NOT NULL DEFAULT 0;
ALTER TABLE public.checklist_bank_items
  ADD CONSTRAINT checklist_bank_items_proses_id_fkey
  FOREIGN KEY (proses_id) REFERENCES public.proses(id) ON DELETE RESTRICT;
CREATE INDEX IF NOT EXISTS idx_checklist_bank_items_proses_id ON public.checklist_bank_items(proses_id);
WITH candidates AS (
  SELECT b.id, (array_agg(p.id))[1] AS proses_id
  FROM public.checklist_bank_items b
  JOIN public.proses p ON p.nama_proses = b.proses
  GROUP BY b.id
  HAVING count(*) = 1
)
UPDATE public.checklist_bank_items b SET proses_id = c.proses_id
FROM candidates c WHERE c.id = b.id AND b.proses_id IS NULL;

ALTER TABLE public.checklist_bank_items DROP CONSTRAINT IF EXISTS checklist_bank_items_kelompok_ipo_check;
ALTER TABLE public.checklist_bank_items ADD CONSTRAINT checklist_bank_items_kelompok_ipo_check
  CHECK (kelompok_ipo IN ('Pertanyaan Umum','Input Proses','Method Proses','Output Proses','Resource','Analisa Risiko'));
REVOKE INSERT,UPDATE,DELETE ON public.checklist_bank_items FROM anon;
ALTER TABLE public.checklist_items DROP CONSTRAINT IF EXISTS checklist_items_kelompok_ipo_check;
ALTER TABLE public.checklist_items ADD CONSTRAINT checklist_items_kelompok_ipo_check
  CHECK (kelompok_ipo IN ('Pertanyaan Umum','Input Proses','Method Proses','Output Proses','Resource','Analisa Risiko'));
ALTER TABLE public.checklist_items ADD COLUMN IF NOT EXISTS urutan_tampil integer NOT NULL DEFAULT 0;
CREATE INDEX IF NOT EXISTS idx_checklist_bank_items_process_order ON public.checklist_bank_items(proses_id,urutan_tampil);
CREATE INDEX IF NOT EXISTS idx_checklist_items_checklist_order ON public.checklist_items(checklist_id,urutan_tampil);

DROP POLICY IF EXISTS anon_insert_checklist_bank_items ON public.checklist_bank_items;
DROP POLICY IF EXISTS anon_update_checklist_bank_items ON public.checklist_bank_items;
DROP POLICY IF EXISTS anon_delete_checklist_bank_items ON public.checklist_bank_items;
DROP POLICY IF EXISTS checklist_bank_admin_insert ON public.checklist_bank_items;
DROP POLICY IF EXISTS checklist_bank_admin_update ON public.checklist_bank_items;
DROP POLICY IF EXISTS checklist_bank_admin_delete ON public.checklist_bank_items;
CREATE POLICY checklist_bank_admin_insert ON public.checklist_bank_items FOR INSERT TO authenticated WITH CHECK (public.is_admin_identity());
CREATE POLICY checklist_bank_admin_update ON public.checklist_bank_items FOR UPDATE TO authenticated USING (public.is_admin_identity()) WITH CHECK (public.is_admin_identity());
CREATE POLICY checklist_bank_admin_delete ON public.checklist_bank_items FOR DELETE TO authenticated USING (public.is_admin_identity());

-- Manufacturing audit rows own their source text. A snapshot is captured on insertion
-- or when linking a different bank row; later bank edits never refresh it.
ALTER TABLE public.checklist_manufaktur_bank_items ADD COLUMN IF NOT EXISTS target_audience text;
ALTER TABLE public.checklist_manufaktur_bank_items
  ADD COLUMN IF NOT EXISTS source_file text,
  ADD COLUMN IF NOT EXISTS source_worksheets text[] NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS source_reference jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(source_reference)='object');
ALTER TABLE public.checklist_manufaktur_items
  ADD COLUMN IF NOT EXISTS bagian_snapshot text,
  ADD COLUMN IF NOT EXISTS target_audience_snapshot text,
  ADD COLUMN IF NOT EXISTS nomor_snapshot text,
  ADD COLUMN IF NOT EXISTS klausul_snapshot text,
  ADD COLUMN IF NOT EXISTS item_pemeriksaan_snapshot text;
UPDATE public.checklist_manufaktur_items i
SET bagian_snapshot=b.bagian, target_audience_snapshot=b.target_audience,
    nomor_snapshot=b.nomor, klausul_snapshot=b.klausul,
    item_pemeriksaan_snapshot=b.item_pemeriksaan
FROM public.checklist_manufaktur_bank_items b
WHERE i.bank_item_id=b.id
;

CREATE OR REPLACE FUNCTION public.capture_manufacturing_item_snapshot()
RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.bank_item_id IS NOT DISTINCT FROM OLD.bank_item_id THEN
    NEW.bagian_snapshot := OLD.bagian_snapshot;
    NEW.target_audience_snapshot := OLD.target_audience_snapshot;
    NEW.nomor_snapshot := OLD.nomor_snapshot;
    NEW.klausul_snapshot := OLD.klausul_snapshot;
    NEW.item_pemeriksaan_snapshot := OLD.item_pemeriksaan_snapshot;
    RETURN NEW;
  END IF;
  -- ON DELETE SET NULL and explicit unlinking must not erase the copied audit text.
  IF TG_OP = 'UPDATE' AND NEW.bank_item_id IS NULL AND OLD.bank_item_id IS NOT NULL THEN
    NEW.bagian_snapshot := OLD.bagian_snapshot;
    NEW.target_audience_snapshot := OLD.target_audience_snapshot;
    NEW.nomor_snapshot := OLD.nomor_snapshot;
    NEW.klausul_snapshot := OLD.klausul_snapshot;
    NEW.item_pemeriksaan_snapshot := OLD.item_pemeriksaan_snapshot;
    RETURN NEW;
  END IF;
  IF NEW.bank_item_id IS NULL THEN
    NEW.bagian_snapshot := NULL; NEW.target_audience_snapshot := NULL;
    NEW.nomor_snapshot := NULL; NEW.klausul_snapshot := NULL;
    NEW.item_pemeriksaan_snapshot := NULL;
  ELSE
    SELECT b.bagian,b.target_audience,b.nomor,b.klausul,b.item_pemeriksaan
    INTO NEW.bagian_snapshot,NEW.target_audience_snapshot,NEW.nomor_snapshot,
         NEW.klausul_snapshot,NEW.item_pemeriksaan_snapshot
    FROM public.checklist_manufaktur_bank_items b WHERE b.id=NEW.bank_item_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Bank Checklist Manufaktur tidak ditemukan'; END IF;
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS trg_capture_manufacturing_item_snapshot ON public.checklist_manufaktur_items;
CREATE TRIGGER trg_capture_manufacturing_item_snapshot
BEFORE INSERT OR UPDATE OF bank_item_id ON public.checklist_manufaktur_items
FOR EACH ROW EXECUTE FUNCTION public.capture_manufacturing_item_snapshot();

-- Product reusable bank: Template -> Phase -> Category -> executable Item.
CREATE TABLE public.checklist_produk_bank_templates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  proses_id uuid NOT NULL REFERENCES public.proses(id) ON DELETE RESTRICT,
  nama text NOT NULL,
  versi text,
  status text NOT NULL DEFAULT 'Aktif' CHECK (status IN ('Aktif','Nonaktif')),
  source_file text,
  source_sheet text,
  source_reference jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(source_reference)='object'),
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (proses_id,nama,versi)
);
CREATE TABLE public.checklist_produk_bank_phases (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  template_id uuid NOT NULL REFERENCES public.checklist_produk_bank_templates(id) ON DELETE CASCADE,
  nama_fase text NOT NULL,
  nama_proses text,
  inspection_result_chart boolean,
  no_inspection_standard text,
  urutan_tampil integer NOT NULL DEFAULT 0,
  source_reference jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(source_reference)='object'),
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX idx_produk_bank_template_process_name_version ON public.checklist_produk_bank_templates(proses_id,nama,COALESCE(versi,''));
CREATE TABLE public.checklist_produk_bank_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phase_id uuid NOT NULL REFERENCES public.checklist_produk_bank_phases(id) ON DELETE CASCADE,
  nama_kategori text NOT NULL,
  guidance text,
  alat_pemeriksaan text,
  standar_kriteria text,
  sample_requirement_text text,
  sample_count numeric CHECK(sample_count IS NULL OR sample_count >= 0),
  sample_unit text,
  urutan_tampil integer NOT NULL DEFAULT 0,
  source_reference jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(source_reference)='object'),
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.checklist_produk_bank_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id uuid NOT NULL REFERENCES public.checklist_produk_bank_categories(id) ON DELETE CASCADE,
  item_pemeriksaan text NOT NULL,
  alat_pemeriksaan text,
  standar_kriteria text,
  sample_requirement_text text,
  sample_count numeric CHECK(sample_count IS NULL OR sample_count >= 0),
  sample_unit text,
  urutan_tampil integer NOT NULL DEFAULT 0,
  source_reference jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(source_reference)='object'),
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_produk_bank_templates_process_status ON public.checklist_produk_bank_templates(proses_id,status);
CREATE INDEX idx_produk_bank_phases_template_order ON public.checklist_produk_bank_phases(template_id,urutan_tampil);
CREATE INDEX idx_produk_bank_categories_phase_order ON public.checklist_produk_bank_categories(phase_id,urutan_tampil);
CREATE INDEX idx_produk_bank_items_category_order ON public.checklist_produk_bank_items(category_id,urutan_tampil);
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['checklist_produk_bank_templates','checklist_produk_bank_phases','checklist_produk_bank_categories','checklist_produk_bank_items'] LOOP
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.update_updated_at()',t||'_updated_at',t);
  END LOOP;
END $$;
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['checklist_produk_bank_templates','checklist_produk_bank_phases','checklist_produk_bank_categories','checklist_produk_bank_items'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO authenticated USING (public.is_admin_identity())',t||'_admin_select',t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR INSERT TO authenticated WITH CHECK (public.is_admin_identity())',t||'_admin_insert',t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR UPDATE TO authenticated USING (public.is_admin_identity()) WITH CHECK (public.is_admin_identity())',t||'_admin_update',t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR DELETE TO authenticated USING (public.is_admin_identity())',t||'_admin_delete',t);
  END LOOP;
END $$;
REVOKE ALL ON public.checklist_produk_bank_templates,public.checklist_produk_bank_phases,public.checklist_produk_bank_categories,public.checklist_produk_bank_items FROM anon,PUBLIC;
GRANT SELECT,INSERT,UPDATE,DELETE ON public.checklist_produk_bank_templates,public.checklist_produk_bank_phases,public.checklist_produk_bank_categories,public.checklist_produk_bank_items TO authenticated;

ALTER TABLE public.checklist_produk
  ADD COLUMN IF NOT EXISTS bank_template_id uuid REFERENCES public.checklist_produk_bank_templates(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS bank_template_name_snapshot text,
  ADD COLUMN IF NOT EXISTS bank_template_version_snapshot text;
ALTER TABLE public.checklist_produk_fase ADD COLUMN IF NOT EXISTS bank_phase_id uuid REFERENCES public.checklist_produk_bank_phases(id) ON DELETE SET NULL;
ALTER TABLE public.checklist_produk_fase ADD COLUMN IF NOT EXISTS inspection_result_chart_snapshot boolean;
ALTER TABLE public.checklist_produk_fase ADD COLUMN IF NOT EXISTS no_inspection_standard_snapshot text;
ALTER TABLE public.checklist_produk_items
  ADD COLUMN IF NOT EXISTS bank_item_id uuid REFERENCES public.checklist_produk_bank_items(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS bank_category_id uuid REFERENCES public.checklist_produk_bank_categories(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS sample_requirement_text text,
  ADD COLUMN IF NOT EXISTS sample_count numeric CHECK(sample_count IS NULL OR sample_count >= 0),
  ADD COLUMN IF NOT EXISTS sample_unit text;
CREATE INDEX idx_checklist_produk_bank_template_id ON public.checklist_produk(bank_template_id);
CREATE INDEX idx_checklist_produk_fase_bank_phase_id ON public.checklist_produk_fase(bank_phase_id);
CREATE INDEX idx_checklist_produk_items_bank_item_id ON public.checklist_produk_items(bank_item_id);
CREATE INDEX idx_checklist_produk_items_bank_category_id ON public.checklist_produk_items(bank_category_id);

-- Existing historical phases start with their then-current values.
UPDATE public.checklist_produk_fase SET inspection_result_chart_snapshot=inspection_result_chart,
  no_inspection_standard_snapshot=no_inspection_standard
WHERE inspection_result_chart_snapshot IS NULL AND no_inspection_standard_snapshot IS NULL;

-- Preserve source text and create stable audit-owned category guidance records.
CREATE TABLE public.checklist_produk_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  fase_id uuid NOT NULL REFERENCES public.checklist_produk_fase(id) ON DELETE CASCADE,
  bank_category_id uuid REFERENCES public.checklist_produk_bank_categories(id) ON DELETE SET NULL,
  nama_kategori_snapshot text NOT NULL,
  guidance_snapshot text,
  alat_pemeriksaan_snapshot text,
  standar_kriteria_snapshot text,
  sample_requirement_text_snapshot text,
  sample_count_snapshot numeric,
  sample_unit_snapshot text,
  urutan_tampil integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TRIGGER checklist_produk_categories_updated_at BEFORE UPDATE ON public.checklist_produk_categories
FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();
ALTER TABLE public.checklist_produk_items ADD COLUMN IF NOT EXISTS category_snapshot_id uuid REFERENCES public.checklist_produk_categories(id) ON DELETE SET NULL;
CREATE INDEX idx_checklist_produk_categories_phase_order ON public.checklist_produk_categories(fase_id,urutan_tampil);
CREATE INDEX idx_checklist_produk_categories_bank_id ON public.checklist_produk_categories(bank_category_id);
ALTER TABLE public.checklist_produk_categories ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.checklist_produk_categories FROM anon,PUBLIC;
CREATE POLICY checklist_produk_categories_select ON public.checklist_produk_categories FOR SELECT TO authenticated USING (
  public.is_admin_identity() OR public.current_auditor_is_lead_auditor() OR EXISTS(
    SELECT 1 FROM public.checklist_produk_fase f JOIN public.checklist_produk c ON c.id=f.checklist_produk_id
    WHERE f.id=checklist_produk_categories.fase_id AND public.auditor_can_access_instruction_row(c.row_id)
  )
);
CREATE POLICY checklist_produk_categories_insert ON public.checklist_produk_categories FOR INSERT TO authenticated WITH CHECK (public.is_admin_identity());
CREATE POLICY checklist_produk_categories_update ON public.checklist_produk_categories FOR UPDATE TO authenticated USING (public.is_admin_identity()) WITH CHECK (public.is_admin_identity());
CREATE POLICY checklist_produk_categories_delete ON public.checklist_produk_categories FOR DELETE TO authenticated USING (public.is_admin_identity());

-- Product clone is one transaction (function invocation), idempotent per instruction row.
CREATE OR REPLACE FUNCTION public.create_product_checklist_from_template(p_row_id uuid,p_template_id uuid)
RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, public AS $$
DECLARE v_row public.audit_instruction_rows%ROWTYPE; v_template public.checklist_produk_bank_templates%ROWTYPE; v_checklist uuid; v_phase public.checklist_produk_bank_phases%ROWTYPE; v_phase_id uuid; v_category public.checklist_produk_bank_categories%ROWTYPE; v_category_id uuid; v_item public.checklist_produk_bank_items%ROWTYPE;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('product-checklist-template'),hashtext(p_row_id::text));
  SELECT * INTO v_row FROM public.audit_instruction_rows WHERE id=p_row_id;
  IF NOT FOUND OR v_row.tipe_baris <> 'AuditProduk' THEN RAISE EXCEPTION 'Template Produk hanya dapat dipakai pada baris AuditProduk'; END IF;
  IF v_row.team_master_id IS NULL THEN RAISE EXCEPTION 'Pilih dan kunci Tim Audit sebelum membuat Checklist Produk'; END IF;
  IF EXISTS(SELECT 1 FROM public.checklist_produk WHERE row_id=p_row_id) THEN SELECT id INTO v_checklist FROM public.checklist_produk WHERE row_id=p_row_id ORDER BY created_at LIMIT 1; RETURN v_checklist; END IF;
  SELECT * INTO v_template FROM public.checklist_produk_bank_templates WHERE id=p_template_id AND status='Aktif' AND proses_id=v_row.proses_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Template Produk tidak aktif atau tidak sesuai proses yang dipilih pada Instruksi Audit'; END IF;
  INSERT INTO public.checklist_produk(row_id,kode_audit,nama_inspector,kualifikasi_inspector,bank_template_id,bank_template_name_snapshot,bank_template_version_snapshot)
  VALUES(v_row.id,v_row.kode_audit,v_row.nama_auditor_produk,v_row.kualifikasi,p_template_id,v_template.nama,v_template.versi) RETURNING id INTO v_checklist;
  FOR v_phase IN SELECT * FROM public.checklist_produk_bank_phases WHERE template_id=p_template_id ORDER BY urutan_tampil,id LOOP
    INSERT INTO public.checklist_produk_fase(checklist_produk_id,nama_fase,nama_proses,inspection_result_chart,no_inspection_standard,bank_phase_id,inspection_result_chart_snapshot,no_inspection_standard_snapshot,urutan_tampil)
    VALUES(v_checklist,v_phase.nama_fase,v_phase.nama_proses,COALESCE(v_phase.inspection_result_chart,false),v_phase.no_inspection_standard,v_phase.id,v_phase.inspection_result_chart,v_phase.no_inspection_standard,v_phase.urutan_tampil) RETURNING id INTO v_phase_id;
    FOR v_category IN SELECT * FROM public.checklist_produk_bank_categories WHERE phase_id=v_phase.id ORDER BY urutan_tampil,id LOOP
      INSERT INTO public.checklist_produk_categories(fase_id,bank_category_id,nama_kategori_snapshot,guidance_snapshot,alat_pemeriksaan_snapshot,standar_kriteria_snapshot,sample_requirement_text_snapshot,sample_count_snapshot,sample_unit_snapshot,urutan_tampil)
      VALUES(v_phase_id,v_category.id,v_category.nama_kategori,v_category.guidance,v_category.alat_pemeriksaan,v_category.standar_kriteria,v_category.sample_requirement_text,v_category.sample_count,v_category.sample_unit,v_category.urutan_tampil) RETURNING id INTO v_category_id;
      FOR v_item IN SELECT * FROM public.checklist_produk_bank_items WHERE category_id=v_category.id ORDER BY urutan_tampil,id LOOP
        INSERT INTO public.checklist_produk_items(fase_id,kategori,item_pemeriksaan,alat_pemeriksaan,standar_kriteria,bank_item_id,bank_category_id,category_snapshot_id,sample_requirement_text,sample_count,sample_unit,urutan_tampil)
        VALUES(v_phase_id,v_category.nama_kategori,v_item.item_pemeriksaan,COALESCE(v_item.alat_pemeriksaan,v_category.alat_pemeriksaan),COALESCE(v_item.standar_kriteria,v_category.standar_kriteria),v_item.id,v_category.id,v_category_id,COALESCE(v_item.sample_requirement_text,v_category.sample_requirement_text),COALESCE(v_item.sample_count,v_category.sample_count),COALESCE(v_item.sample_unit,v_category.sample_unit),v_item.urutan_tampil);
      END LOOP;
    END LOOP;
  END LOOP;
  RETURN v_checklist;
END $$;
REVOKE ALL ON FUNCTION public.create_product_checklist_from_template(uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.create_product_checklist_from_template(uuid,uuid) TO authenticated;

-- Keep all three initialization paths atomic and type-scoped. Manufacturing is one
-- shared bank for both AuditManufaktur and AuditShift; no process predicate is used.
CREATE OR REPLACE FUNCTION public.create_manufacturing_checklist_from_row(p_row_id uuid) RETURNS uuid
LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, public AS $$
DECLARE v_row public.audit_instruction_rows%ROWTYPE; v_id uuid; v_jenis jsonb; v_nama_seksi text;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('manufacturing-checklist'),hashtext(p_row_id::text));
  SELECT * INTO v_row FROM public.audit_instruction_rows WHERE id=p_row_id;
  IF NOT FOUND OR v_row.tipe_baris NOT IN ('AuditManufaktur','AuditShift') THEN
    RAISE EXCEPTION 'Checklist Manufaktur/Shift hanya dapat dibuat dari AuditManufaktur atau AuditShift';
  END IF;
  IF v_row.team_master_id IS NULL THEN RAISE EXCEPTION 'Pilih dan kunci Tim Audit sebelum membuat checklist'; END IF;
  SELECT id INTO v_id FROM public.checklist_manufaktur_shift WHERE row_id=p_row_id ORDER BY created_at LIMIT 1;
  IF v_id IS NOT NULL THEN RETURN v_id; END IF;
  SELECT COALESCE(jsonb_agg(jsonb_build_object('plant_id',m->>'plant_id','plant_nama',p.nama,'shift_id',m->>'shift_id','shift_nama',s.nama) ORDER BY p.urutan_tampil,s.urutan_tampil),'[]')
    INTO v_jenis FROM jsonb_array_elements(v_row.matriks_manufaktur_shift_marks)m
    LEFT JOIN public.plants p ON p.id=(m->>'plant_id')::uuid
    LEFT JOIN public.shifts s ON s.id=(m->>'shift_id')::uuid AND s.plant_id=p.id;
  SELECT max(sec.nama) INTO v_nama_seksi FROM jsonb_array_elements(v_row.seksi_marks)mark
    JOIN public.seksi sec ON sec.id=(mark->>'seksi_id')::uuid WHERE mark->>'tipe'='target' HAVING count(*)=1;
  INSERT INTO public.checklist_manufaktur_shift(row_id,kode_audit,jenis_checklist,nama_seksi,manager_proses_line_leader,tanggal_audit,auditor,status,kode_dokumen)
    VALUES(v_row.id,v_row.kode_audit,v_jenis,v_nama_seksi,v_row.pemilik_proses,v_row.tanggal_pelaksanaan_audit,'[]'::jsonb,'Draft','Q-120-ISE-001-FORM-007') RETURNING id INTO v_id;
  INSERT INTO public.checklist_manufaktur_items(checklist_id,bank_item_id,bagian_snapshot,target_audience_snapshot,nomor_snapshot,klausul_snapshot,item_pemeriksaan_snapshot,urutan_tampil)
    SELECT v_id,b.id,b.bagian,b.target_audience,b.nomor,b.klausul,b.item_pemeriksaan,b.urutan_tampil
    FROM public.checklist_manufaktur_bank_items b WHERE b.status='Aktif' ORDER BY b.urutan_tampil,b.bagian,b.nomor;
  RETURN v_id;
END $$;
REVOKE EXECUTE ON FUNCTION public.create_manufacturing_checklist_from_row(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.create_manufacturing_checklist_from_row(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.finding_source_context(p_type text, p_item uuid)
RETURNS TABLE(instruction_row_id uuid,kode_audit text,note text,reference_suggestion text,auditee_area text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public AS $$
  SELECT c.row_id,c.kode_audit,i.komentar_auditor,i.klausul,concat_ws(' / ',p.nama_proses,NULLIF(c.seksi_auditee::text,'{}'))
  FROM public.checklist_items i JOIN public.checklists c ON c.id=i.checklist_id
  LEFT JOIN public.audit_instruction_rows r ON r.id=c.row_id LEFT JOIN public.proses p ON p.id=r.proses_id
  WHERE p_type='ChecklistSistem' AND i.id=p_item
  UNION ALL
  SELECT c.row_id,c.kode_audit,i.hasil_pengamatan,i.klausul_snapshot,concat_ws(' / ',p.nama_proses,c.nama_seksi)
  FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
  LEFT JOIN public.audit_instruction_rows r ON r.id=c.row_id LEFT JOIN public.proses p ON p.id=r.proses_id
  WHERE p_type='ChecklistManufakturShift' AND i.id=p_item
  UNION ALL
  SELECT c.row_id,c.kode_audit,i.hasil_pemeriksaan,i.standar_kriteria,concat_ws(' / ',p.nama_proses,f.nama_fase)
  FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id
  JOIN public.checklist_produk c ON c.id=f.checklist_produk_id
  LEFT JOIN public.audit_instruction_rows r ON r.id=c.row_id LEFT JOIN public.proses p ON p.id=r.proses_id
  WHERE p_type='ChecklistProduk' AND i.id=p_item
$$;
REVOKE ALL ON FUNCTION public.finding_source_context(text,uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.finding_source_context(text,uuid) FROM anon,authenticated;

CREATE OR REPLACE FUNCTION public.audit_execution_blockers(p_row_id uuid)
RETURNS text[] LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path = pg_catalog, public AS $$
DECLARE v_row public.audit_instruction_rows%ROWTYPE; v_messages text[]:=ARRAY[]::text[]; v_count integer; v_item record; v_f public.findings%ROWTYPE;
BEGIN
  SELECT * INTO v_row FROM public.audit_instruction_rows WHERE id=p_row_id;
  IF NOT FOUND THEN RETURN ARRAY['Audit belum dapat diselesaikan. Baris Instruksi Audit tidak ditemukan.']; END IF;
  IF v_row.tipe_baris='Reguler' THEN
    SELECT count(*) INTO v_count FROM public.checklists WHERE row_id=p_row_id;
    IF v_count=0 THEN v_messages:=array_append(v_messages,'Audit belum dapat diselesaikan. Checklist Sistem belum dibuat.');
    ELSE
      SELECT count(*) INTO v_count FROM public.checklist_items i JOIN public.checklists c ON c.id=i.checklist_id WHERE c.row_id=p_row_id;
      IF v_count=0 THEN v_messages:=array_append(v_messages,'Audit belum dapat diselesaikan. Checklist Sistem belum memiliki item.'); END IF;
      FOR v_item IN SELECT i.id,i.nomor,i.pertanyaan_utama AS label,i.hasil,i.komentar_auditor,i.finding_id FROM public.checklist_items i JOIN public.checklists c ON c.id=i.checklist_id WHERE c.row_id=p_row_id LOOP
        IF v_item.hasil IS NULL THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Pertanyaan Checklist nomor %s belum memiliki Judgement.',COALESCE(v_item.nomor,'-'))); END IF;
        IF COALESCE(btrim(v_item.komentar_auditor),'')='' THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Pertanyaan Checklist nomor %s belum memiliki Hasil Observasi.',COALESCE(v_item.nomor,'-')));
        ELSIF v_item.hasil IN ('A','B','C') AND v_item.finding_id IS NULL THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Item Checklist %L kategori %s belum memiliki Temuan terhubung.',v_item.label,v_item.hasil)); END IF;
      END LOOP;
    END IF;
  ELSIF v_row.tipe_baris='AuditProduk' THEN
    SELECT count(*) INTO v_count FROM public.checklist_produk WHERE row_id=p_row_id;
    IF v_count=0 THEN v_messages:=array_append(v_messages,'Audit belum dapat diselesaikan. Checklist Produk belum dibuat.');
    ELSE
      IF EXISTS(SELECT 1 FROM public.checklist_produk WHERE row_id=p_row_id AND status<>'Selesai') THEN v_messages:=array_append(v_messages,'Audit belum dapat diselesaikan. Checklist Produk belum ditandai Selesai.'); END IF;
      SELECT count(*) INTO v_count FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id=p_row_id;
      IF v_count=0 THEN v_messages:=array_append(v_messages,'Audit belum dapat diselesaikan. Checklist Produk belum memiliki item.'); END IF;
      FOR v_item IN SELECT i.id,i.item_pemeriksaan AS label,i.judgment,i.hasil_pemeriksaan,i.finding_kategori,i.finding_id FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id=p_row_id LOOP
        IF v_item.judgment IS NULL THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Item Produk %L belum memiliki Judgement.',v_item.label)); END IF;
        IF COALESCE(btrim(v_item.hasil_pemeriksaan),'')='' THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Item Produk %L belum memiliki Hasil Pemeriksaan.',v_item.label));
        ELSIF v_item.judgment='NG' AND (v_item.finding_kategori IS NULL OR v_item.finding_id IS NULL) THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Item Produk %L berstatus NG tetapi kategori/Temuan belum lengkap.',v_item.label)); END IF;
      END LOOP;
    END IF;
  ELSE
    SELECT count(*) INTO v_count FROM public.checklist_manufaktur_shift WHERE row_id=p_row_id;
    IF v_count=0 THEN v_messages:=array_append(v_messages,'Audit belum dapat diselesaikan. Checklist Manufaktur/Shift belum dibuat.');
    ELSE
      IF EXISTS(SELECT 1 FROM public.checklist_manufaktur_shift WHERE row_id=p_row_id AND status<>'Selesai') THEN v_messages:=array_append(v_messages,'Audit belum dapat diselesaikan. Checklist Manufaktur/Shift belum ditandai Selesai.'); END IF;
      SELECT count(*) INTO v_count FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id WHERE c.row_id=p_row_id;
      IF v_count=0 THEN v_messages:=array_append(v_messages,'Audit belum dapat diselesaikan. Checklist Manufaktur/Shift belum memiliki item.'); END IF;
      FOR v_item IN SELECT i.id,COALESCE(i.item_pemeriksaan_snapshot,i.no_proses_dicek,'Tanpa nama') AS label,i.hasil,i.hasil_pengamatan,i.finding_id FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id WHERE c.row_id=p_row_id LOOP
        IF v_item.hasil IS NULL THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Item Manufaktur/Shift %L belum memiliki Judgement.',v_item.label)); END IF;
        IF COALESCE(btrim(v_item.hasil_pengamatan),'')='' THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Item Manufaktur/Shift %L belum memiliki Hasil Pengamatan.',v_item.label));
        ELSIF v_item.hasil IN ('A','B','C') AND v_item.finding_id IS NULL THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Item Manufaktur/Shift %L kategori %s belum memiliki Temuan terhubung.',v_item.label,v_item.hasil)); END IF;
      END LOOP;
    END IF;
  END IF;
  FOR v_f IN SELECT * FROM public.findings WHERE instruction_row_id=p_row_id ORDER BY kode_temuan LOOP
    IF COALESCE(btrim(v_f.problem),'')='' THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Temuan %s belum memiliki Problem.',v_f.kode_temuan)); END IF;
    IF COALESCE(btrim(v_f.location),'')='' THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Temuan %s belum memiliki Location.',v_f.kode_temuan)); END IF;
    IF COALESCE(btrim(v_f.objective_evidence),'')='' THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Temuan %s belum memiliki Objective Evidence.',v_f.kode_temuan)); END IF;
    IF v_f.auditor_penemu_id IS NULL THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Temuan %s belum memiliki Auditor Penemu.',v_f.kode_temuan)); END IF;
    IF v_f.tanggal_temuan IS NULL THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Temuan %s belum memiliki Tanggal Temuan.',v_f.kode_temuan)); END IF;
    IF v_f.kategori='C' AND COALESCE(btrim(v_f.saran_perbaikan),'')='' THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Temuan %s kategori C belum memiliki Saran Perbaikan.',v_f.kode_temuan));
    ELSIF v_f.kategori IN ('A','B') AND COALESCE(btrim(v_f.reference),'')='' THEN v_messages:=array_append(v_messages,format('Audit belum dapat diselesaikan. Temuan %s kategori %s belum memiliki Reference.',v_f.kode_temuan,v_f.kategori)); END IF;
  END LOOP;
  RETURN v_messages;
END $$;
ALTER FUNCTION public.audit_execution_blockers(uuid) SECURITY INVOKER;
REVOKE ALL PRIVILEGES ON FUNCTION public.audit_execution_blockers(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.audit_execution_blockers(uuid) TO anon,authenticated;

GRANT SELECT,INSERT,UPDATE,DELETE ON public.checklist_produk_categories TO authenticated;

