-- P1B.1 behavioral regression. Run only in a disposable local Supabase database
-- after the P1A2 baseline, P1B, and the two corrective migrations are applied.
-- The fixture records are committed so a separate pair of sessions can exercise
-- clone concurrency; run the matching cleanup script afterward.
BEGIN;

INSERT INTO public.proses(id,nama_proses,kode_proses) VALUES
 ('10000000-0000-4000-8000-000000000011','P1B1 Process A','P1B1-A'),
 ('10000000-0000-4000-8000-000000000012','P1B1 Process B','P1B1-B'),
 ('10000000-0000-4000-8000-000000000013','P1B1 Other Process','P1B1-C');
INSERT INTO public.audit_plans(id,tahun,tanggal_berlaku,kode_dokumen) VALUES
 ('20000000-0000-4000-8000-000000000011',2198,'2198-01-01','P1B1-PLAN');
INSERT INTO public.audit_programs(id,plan_id,jenis_ronde,tahun,tanggal_dibuat) VALUES
 ('21000000-0000-4000-8000-000000000011','20000000-0000-4000-8000-000000000011','Berkala',2198,'2198-01-01');
INSERT INTO public.audit_instructions(id,program_id,tahun_fiskal,tujuan_audit) VALUES
 ('22000000-0000-4000-8000-000000000011','21000000-0000-4000-8000-000000000011',2198,'P1B1 disposable behavior fixture');
INSERT INTO public.auditors(id,nama,tanggal_berlaku,status) VALUES
 ('30000000-0000-4000-8000-000000000011','P1B1 Team A Auditor','2199-01-01','Aktif'),
 ('30000000-0000-4000-8000-000000000012','P1B1 Team B Auditor','2199-01-01','Aktif');
INSERT INTO public.audit_team_masters(id,kode_tim,nama_tim,plan_id,status) VALUES
 ('31000000-0000-4000-8000-000000000011','P1B1-TEAM-A','P1B1 Team A','20000000-0000-4000-8000-000000000011','Aktif'),
 ('31000000-0000-4000-8000-000000000012','P1B1-TEAM-B','P1B1 Team B','20000000-0000-4000-8000-000000000011','Aktif');
INSERT INTO public.audit_team_master_members(team_id,auditor_id,peran,is_team_leader) VALUES
 ('31000000-0000-4000-8000-000000000011','30000000-0000-4000-8000-000000000011','Lead',true),
 ('31000000-0000-4000-8000-000000000012','30000000-0000-4000-8000-000000000012','Lead',true);
SELECT public.lock_audit_team_master('31000000-0000-4000-8000-000000000011');
SELECT public.lock_audit_team_master('31000000-0000-4000-8000-000000000012');

INSERT INTO auth.users(id,aud,role,email,created_at,updated_at,raw_app_meta_data,raw_user_meta_data) VALUES
 ('40000000-0000-4000-8000-000000000011','authenticated','authenticated','p1b1-admin@example.invalid',now(),now(),'{}','{}'),
 ('40000000-0000-4000-8000-000000000012','authenticated','authenticated','p1b1-team-a@example.invalid',now(),now(),'{}','{}'),
 ('40000000-0000-4000-8000-000000000013','authenticated','authenticated','p1b1-team-b@example.invalid',now(),now(),'{}','{}');
INSERT INTO public.user_profiles(id,display_name,identity_type,status) VALUES
 ('40000000-0000-4000-8000-000000000011','P1B1 Admin','ADMIN','Aktif'),
 ('40000000-0000-4000-8000-000000000012','P1B1 Team A Auditor','AUDITOR','Aktif'),
 ('40000000-0000-4000-8000-000000000013','P1B1 Team B Auditor','AUDITOR','Aktif');
INSERT INTO public.user_auditor_links(user_id,auditor_id,is_lead_auditor) VALUES
 ('40000000-0000-4000-8000-000000000012','30000000-0000-4000-8000-000000000011',false),
 ('40000000-0000-4000-8000-000000000013','30000000-0000-4000-8000-000000000012',false);
INSERT INTO public.user_audit_plan_assignments(user_id,plan_id,team_id,status) VALUES
 ('40000000-0000-4000-8000-000000000012','20000000-0000-4000-8000-000000000011','31000000-0000-4000-8000-000000000011','Aktif'),
 ('40000000-0000-4000-8000-000000000013','20000000-0000-4000-8000-000000000011','31000000-0000-4000-8000-000000000012','Aktif');

INSERT INTO public.audit_instruction_rows(id,instruction_id,kode_audit,team_master_id,proses_id,tipe_baris,tanggal_pelaksanaan_audit,nama_auditor_produk,kualifikasi) VALUES
 ('50000000-0000-4000-8000-000000000011','22000000-0000-4000-8000-000000000011','QA-920001','31000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000011','Reguler','2198-01-01',NULL,NULL),
 ('50000000-0000-4000-8000-000000000012','22000000-0000-4000-8000-000000000011','QA-920002','31000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000011','AuditManufaktur','2198-01-01',NULL,NULL),
 ('50000000-0000-4000-8000-000000000013','22000000-0000-4000-8000-000000000011','QA-920003','31000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000012','AuditShift','2198-01-01',NULL,NULL),
 ('50000000-0000-4000-8000-000000000014','22000000-0000-4000-8000-000000000011','QA-920004','31000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000012','AuditProduk','2198-01-01','P1B1 Inspector','P1B1 Qualification'),
 ('50000000-0000-4000-8000-000000000015','22000000-0000-4000-8000-000000000011','QA-920005','31000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000012','AuditProduk','2198-01-01','P1B1 Inspector','P1B1 Qualification'),
 ('50000000-0000-4000-8000-000000000016','22000000-0000-4000-8000-000000000011','QA-920006','31000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000012','AuditProduk','2198-01-01','P1B1 Inspector','P1B1 Qualification'),
 ('50000000-0000-4000-8000-000000000017','22000000-0000-4000-8000-000000000011','QA-920007','31000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000012','AuditProduk','2198-01-01','P1B1 Inspector','P1B1 Qualification');

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);

-- System Bank CRUD, General Questions, ordering, exact process selection and RLS.
INSERT INTO public.checklist_bank_items(id,proses_id,proses,sub_proses,kelompok_ipo,urutan_tampil,nomor,pertanyaan_utama,status) VALUES
 ('60000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000011','P1B1 Process A','General','Pertanyaan Umum',0,'G-01','General question','Aktif'),
 ('60000000-0000-4000-8000-000000000012','10000000-0000-4000-8000-000000000011','P1B1 Process A','Stage','Input Proses',1,'S-01','First stage question','Aktif'),
 ('60000000-0000-4000-8000-000000000013','10000000-0000-4000-8000-000000000011','P1B1 Process A','Stage','Method Proses',2,'S-02','Second stage question','Aktif'),
 ('60000000-0000-4000-8000-000000000014','10000000-0000-4000-8000-000000000012','P1B1 Process A','Decoy','Input Proses',0,'D-01','Same legacy text, different process ID','Aktif'),
 ('60000000-0000-4000-8000-000000000015',NULL,'P1B1 Process A','Unlinked','Output Proses',0,'U-01','Unlinked row stays unlinked','Aktif'),
 ('60000000-0000-4000-8000-000000000016','10000000-0000-4000-8000-000000000011','P1B1 Process A','Inactive','Output Proses',0,'I-01','Inactive row excluded','Nonaktif');
DO $$ BEGIN
  BEGIN
    INSERT INTO public.checklist_bank_items(proses_id,proses,sub_proses,kelompok_ipo,nomor,pertanyaan_utama)
    VALUES('10000000-0000-4000-8000-000000000011','P1B1 Process A','Bad','Not an IPO group','BAD','Invalid group');
    RAISE EXCEPTION 'P1B1_TEST_UNEXPECTED_GROUP_ACCEPTED';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
END $$;
INSERT INTO public.checklist_bank_items(proses_id,proses,sub_proses,kelompok_ipo,nomor,pertanyaan_utama,status)
VALUES('10000000-0000-4000-8000-000000000011','P1B1 Process A','CRUD','Resource','CRUD-1','CRUD row','Aktif');
UPDATE public.checklist_bank_items SET status='Nonaktif'
WHERE proses_id='10000000-0000-4000-8000-000000000011' AND nomor='CRUD-1';
DO $$ DECLARE v_count integer; BEGIN
  SELECT count(*) INTO v_count FROM public.checklist_bank_items WHERE nomor='CRUD-1' AND status='Nonaktif';
  IF v_count<>1 THEN RAISE EXCEPTION 'System bank Admin CRUD/soft-delete failed'; END IF;
END $$;

INSERT INTO public.checklists(id,row_id,kode_audit,judul_checklist)
VALUES('61000000-0000-4000-8000-000000000011','50000000-0000-4000-8000-000000000011','QA-920001','P1B1 System Checklist');
INSERT INTO public.checklist_items(checklist_id,bank_item_id,sub_proses,kelompok_ipo,urutan_tampil,nomor,klausul,pertanyaan_utama,sub_pertanyaan,metode_verifikasi)
SELECT '61000000-0000-4000-8000-000000000011',b.id,b.sub_proses,b.kelompok_ipo,b.urutan_tampil,b.nomor,b.klausul,b.pertanyaan_utama,b.sub_pertanyaan,'Observasi'
FROM public.checklist_bank_items b
WHERE b.proses_id='10000000-0000-4000-8000-000000000011' AND b.status='Aktif'
ORDER BY b.urutan_tampil,b.nomor;
RESET ROLE;
DO $$ DECLARE v_count integer; v_general_first boolean; v_order text[]; BEGIN
  SELECT count(*) INTO v_count FROM public.checklist_items WHERE checklist_id='61000000-0000-4000-8000-000000000011';
  IF v_count<>3 OR EXISTS(SELECT 1 FROM public.checklist_items WHERE checklist_id='61000000-0000-4000-8000-000000000011' AND bank_item_id='60000000-0000-4000-8000-000000000014') THEN
    RAISE EXCEPTION 'System checklist selection did not use proses_id and active status';
  END IF;
  SELECT (array_agg(kelompok_ipo ORDER BY CASE WHEN kelompok_ipo='Pertanyaan Umum' THEN 0 ELSE 1 END,urutan_tampil,nomor))[1]='Pertanyaan Umum',
         array_agg(nomor ORDER BY urutan_tampil,created_at)
  INTO v_general_first,v_order FROM public.checklist_items WHERE checklist_id='61000000-0000-4000-8000-000000000011';
  IF NOT v_general_first OR v_order<>ARRAY['G-01','S-01','S-02'] THEN RAISE EXCEPTION 'General/order copy regression: %',v_order; END IF;
END $$;
DO $$ BEGIN
  BEGIN DELETE FROM public.proses WHERE id='10000000-0000-4000-8000-000000000011';
    RAISE EXCEPTION 'P1B1_TEST_UNEXPECTED_PROCESS_DELETE';
  EXCEPTION WHEN foreign_key_violation THEN NULL;
  END;
END $$;

-- Shared Manufacturing Bank, snapshot lifecycle and atomic initialization.
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
INSERT INTO public.checklist_manufaktur_bank_items(id,bagian,target_audience,nomor,klausul,item_pemeriksaan,urutan_tampil,status) VALUES
 ('70000000-0000-4000-8000-000000000011','P1B1 Shared Section',E'Operator\nQuality Team','M-01','Clause Original 1',E'Original checklist line one\nOriginal checklist line two',0,'Aktif'),
 ('70000000-0000-4000-8000-000000000012','P1B1 Shared Section','Supervisor','M-02','Clause Original 2','Second source item',1,'Aktif'),
 ('70000000-0000-4000-8000-000000000013','P1B1 Shared Section','Inactive group','M-03','Clause Inactive','Inactive shared item',2,'Nonaktif');
DO $$ DECLARE mfg_id uuid; mfg_again uuid; shift_id uuid; v_count integer; BEGIN
  mfg_id:=public.create_manufacturing_checklist_from_row('50000000-0000-4000-8000-000000000012');
  mfg_again:=public.create_manufacturing_checklist_from_row('50000000-0000-4000-8000-000000000012');
  shift_id:=public.create_manufacturing_checklist_from_row('50000000-0000-4000-8000-000000000013');
  IF mfg_id IS DISTINCT FROM mfg_again THEN RAISE EXCEPTION 'Manufacturing initializer is not idempotent'; END IF;
  SELECT count(*) INTO v_count FROM public.checklist_manufaktur_items WHERE checklist_id=mfg_id AND bank_item_id IN ('70000000-0000-4000-8000-000000000011','70000000-0000-4000-8000-000000000012');
  IF v_count<>2 THEN RAISE EXCEPTION 'AuditManufaktur expected both active disposable shared-bank rows, got %',v_count; END IF;
  SELECT count(*) INTO v_count FROM public.checklist_manufaktur_items WHERE checklist_id=shift_id AND bank_item_id IN ('70000000-0000-4000-8000-000000000011','70000000-0000-4000-8000-000000000012');
  IF v_count<>2 THEN RAISE EXCEPTION 'AuditShift expected both active disposable shared-bank rows, got %',v_count; END IF;
END $$;
RESET ROLE;
DO $$ DECLARE v_count integer; v_text text; BEGIN
  SELECT count(*) INTO v_count FROM public.checklist_manufaktur_items i
  JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
  WHERE c.row_id IN ('50000000-0000-4000-8000-000000000012','50000000-0000-4000-8000-000000000013')
    AND i.bank_item_id='70000000-0000-4000-8000-000000000011'
    AND i.bagian_snapshot='P1B1 Shared Section' AND i.target_audience_snapshot=E'Operator\nQuality Team'
    AND i.nomor_snapshot='M-01' AND i.klausul_snapshot='Clause Original 1'
    AND i.item_pemeriksaan_snapshot=E'Original checklist line one\nOriginal checklist line two';
  IF v_count<>2 THEN RAISE EXCEPTION 'Manufacturing/Shift snapshot capture or shared-bank behavior failed: %',v_count; END IF;
END $$;

-- An ordinary structural update must not rewrite a captured source snapshot.
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
UPDATE public.checklist_manufaktur_items i SET no_proses_dicek='P1B1 ordinary row edit'
FROM public.checklist_manufaktur_shift c
WHERE c.id=i.checklist_id AND c.row_id='50000000-0000-4000-8000-000000000012'
  AND i.bank_item_id='70000000-0000-4000-8000-000000000011';
UPDATE public.checklist_manufaktur_bank_items SET klausul='Clause Changed Current Bank',item_pemeriksaan='Changed current bank wording'
WHERE id='70000000-0000-4000-8000-000000000011';
UPDATE public.checklist_manufaktur_bank_items SET status='Aktif' WHERE id='70000000-0000-4000-8000-000000000013';
UPDATE public.checklist_manufaktur_items i SET bank_item_id='70000000-0000-4000-8000-000000000013'
FROM public.checklist_manufaktur_shift c
WHERE c.id=i.checklist_id AND c.row_id='50000000-0000-4000-8000-000000000012'
  AND i.bank_item_id='70000000-0000-4000-8000-000000000011';
UPDATE public.checklist_manufaktur_bank_items SET klausul='Clause Changed Current Bank 3',item_pemeriksaan='Changed current bank wording 3'
WHERE id='70000000-0000-4000-8000-000000000013';
UPDATE public.checklist_manufaktur_items i SET bank_item_id=NULL
FROM public.checklist_manufaktur_shift c
WHERE c.id=i.checklist_id AND c.row_id='50000000-0000-4000-8000-000000000012'
  AND i.bank_item_id='70000000-0000-4000-8000-000000000013';
INSERT INTO public.checklist_manufaktur_items(checklist_id,bank_item_id,no_proses_dicek,bagian_snapshot,target_audience_snapshot,nomor_snapshot,klausul_snapshot,item_pemeriksaan_snapshot)
SELECT c.id,NULL,'Manual row','Should clear', 'Should clear','M-X','Should clear','Should clear'
FROM public.checklist_manufaktur_shift c WHERE c.row_id='50000000-0000-4000-8000-000000000012';
RESET ROLE;
DO $$ DECLARE v_count integer; v_ref text; v_note text; v_blockers text[]; v_snapshot text; v_expected_judgement text; v_expected_observation text; BEGIN
  SELECT count(*) INTO v_count FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
  WHERE c.row_id='50000000-0000-4000-8000-000000000012' AND i.bank_item_id IS NULL
    AND i.bagian_snapshot='P1B1 Shared Section' AND i.nomor_snapshot='M-03'
    AND i.klausul_snapshot='Clause Inactive' AND i.item_pemeriksaan_snapshot='Inactive shared item';
  IF v_count<>1 THEN RAISE EXCEPTION 'Changing bank link did not refresh snapshot and unlink did not preserve it'; END IF;
  SELECT count(*) INTO v_count FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
  WHERE c.row_id='50000000-0000-4000-8000-000000000012' AND i.no_proses_dicek='Manual row'
    AND i.bank_item_id IS NULL AND i.bagian_snapshot IS NULL AND i.target_audience_snapshot IS NULL
    AND i.nomor_snapshot IS NULL AND i.klausul_snapshot IS NULL AND i.item_pemeriksaan_snapshot IS NULL;
  IF v_count<>1 THEN RAISE EXCEPTION 'Manual Manufacturing row received fabricated bank snapshots'; END IF;
  SELECT reference_suggestion,note INTO v_ref,v_note
  FROM public.finding_source_context('ChecklistManufakturShift',(
    SELECT i.id FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
    WHERE c.row_id='50000000-0000-4000-8000-000000000012' AND i.bank_item_id IS NULL AND i.item_pemeriksaan_snapshot='Inactive shared item' LIMIT 1));
  IF v_ref IS DISTINCT FROM 'Clause Inactive' OR v_note IS NOT NULL THEN
    RAISE EXCEPTION 'Finding source context did not read captured snapshot/observation: %, %',v_ref,v_note;
  END IF;
  SELECT i.item_pemeriksaan_snapshot INTO v_snapshot
  FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
  WHERE c.row_id='50000000-0000-4000-8000-000000000012'
    AND i.bank_item_id IS NULL AND i.nomor_snapshot='M-03';
  IF v_snapshot IS DISTINCT FROM 'Inactive shared item' THEN
    RAISE EXCEPTION 'Completion blocker fixture precondition lost its captured snapshot label: %',v_snapshot;
  END IF;
  v_blockers:=public.audit_execution_blockers('50000000-0000-4000-8000-000000000012');
  v_expected_judgement:=format('Audit belum dapat diselesaikan. Item Manufaktur/Shift %L belum memiliki Judgement.',v_snapshot);
  v_expected_observation:=format('Audit belum dapat diselesaikan. Item Manufaktur/Shift %L belum memiliki Hasil Pengamatan.',v_snapshot);
  IF NOT (v_expected_judgement=ANY(v_blockers)) OR NOT (v_expected_observation=ANY(v_blockers)) THEN
    RAISE EXCEPTION 'Completion blockers omitted expected snapshot-backed messages: %',v_blockers;
  END IF;
  IF EXISTS(SELECT 1 FROM unnest(v_blockers) b WHERE b LIKE '%Changed current bank wording%') THEN
    RAISE EXCEPTION 'Completion blockers read current bank wording instead of the audit snapshot: %',v_blockers;
  END IF;
END $$;

-- Explicit synchronization adds newly active rows, is idempotent, and preserves existing wording.
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
UPDATE public.checklist_manufaktur_bank_items SET status='Aktif' WHERE id='70000000-0000-4000-8000-000000000013';
INSERT INTO public.checklist_manufaktur_items(checklist_id,bank_item_id,urutan_tampil,bagian_snapshot,target_audience_snapshot,nomor_snapshot,klausul_snapshot,item_pemeriksaan_snapshot)
SELECT c.id,b.id,b.urutan_tampil,b.bagian,b.target_audience,b.nomor,b.klausul,b.item_pemeriksaan
FROM public.checklist_manufaktur_shift c CROSS JOIN public.checklist_manufaktur_bank_items b
WHERE c.row_id IN ('50000000-0000-4000-8000-000000000012','50000000-0000-4000-8000-000000000013') AND b.status='Aktif'
  AND NOT EXISTS(SELECT 1 FROM public.checklist_manufaktur_items i WHERE i.checklist_id=c.id AND i.bank_item_id=b.id);
INSERT INTO public.checklist_manufaktur_items(checklist_id,bank_item_id,urutan_tampil,bagian_snapshot,target_audience_snapshot,nomor_snapshot,klausul_snapshot,item_pemeriksaan_snapshot)
SELECT c.id,b.id,b.urutan_tampil,b.bagian,b.target_audience,b.nomor,b.klausul,b.item_pemeriksaan
FROM public.checklist_manufaktur_shift c CROSS JOIN public.checklist_manufaktur_bank_items b
WHERE c.row_id IN ('50000000-0000-4000-8000-000000000012','50000000-0000-4000-8000-000000000013') AND b.status='Aktif'
  AND NOT EXISTS(SELECT 1 FROM public.checklist_manufaktur_items i WHERE i.checklist_id=c.id AND i.bank_item_id=b.id);
RESET ROLE;
DO $$ DECLARE v_count integer; BEGIN
  SELECT count(*) INTO v_count FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
  WHERE c.row_id IN ('50000000-0000-4000-8000-000000000012','50000000-0000-4000-8000-000000000013') AND i.bank_item_id='70000000-0000-4000-8000-000000000013';
  IF v_count<>2 THEN RAISE EXCEPTION 'Explicit sync should add one new shared bank row to both audit types'; END IF;
  IF EXISTS(SELECT 1 FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
    WHERE c.row_id='50000000-0000-4000-8000-000000000013' AND i.bank_item_id='70000000-0000-4000-8000-000000000011'
      AND (i.klausul_snapshot<>'Clause Original 1' OR i.item_pemeriksaan_snapshot<>E'Original checklist line one\nOriginal checklist line two')) THEN
    RAISE EXCEPTION 'Explicit bank sync rewrote historical wording';
  END IF;
END $$;

-- Runtime Manufacturing preparation guard: Auditor may write execution values on a ready
-- checklist but cannot rewrite the audit-time source snapshot, despite the migration-role exception.
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
UPDATE public.checklist_manufaktur_shift SET status='Selesai'
WHERE row_id='50000000-0000-4000-8000-000000000013';
RESET ROLE;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000012',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000012"}',true);
DO $$ DECLARE v_failed boolean:=false; BEGIN
  BEGIN
    UPDATE public.checklist_manufaktur_items i SET item_pemeriksaan_snapshot='Unauthorized snapshot rewrite'
    FROM public.checklist_manufaktur_shift c
    WHERE c.id=i.checklist_id AND c.row_id='50000000-0000-4000-8000-000000000013'
      AND i.bank_item_id='70000000-0000-4000-8000-000000000011';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM NOT LIKE 'Struktur Manufaktur tidak dapat diubah Auditor%' THEN RAISE; END IF;
    v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Auditor rewrote a Manufacturing audit snapshot'; END IF;
END $$;
UPDATE public.checklist_manufaktur_items i SET hasil='O',hasil_pengamatan='P1B1 Team A execution allowed'
FROM public.checklist_manufaktur_shift c
WHERE c.id=i.checklist_id AND c.row_id='50000000-0000-4000-8000-000000000013'
  AND i.bank_item_id='70000000-0000-4000-8000-000000000011';
RESET ROLE;
DO $$ BEGIN
  IF NOT EXISTS(SELECT 1 FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id
    WHERE c.row_id='50000000-0000-4000-8000-000000000013' AND i.bank_item_id='70000000-0000-4000-8000-000000000011'
      AND i.item_pemeriksaan_snapshot=E'Original checklist line one\nOriginal checklist line two'
      AND i.hasil='O' AND i.hasil_pengamatan='P1B1 Team A execution allowed') THEN
    RAISE EXCEPTION 'Manufacturing runtime execution/snapshot immutability regression';
  END IF;
END $$;

-- Atomic Manufacturing failure: a row error must roll back the checklist header and every item.
CREATE FUNCTION public.p1b1_test_fail_manufacturing_item() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.item_pemeriksaan_snapshot='P1B1_FORCE_MFG_FAIL' THEN RAISE EXCEPTION 'P1B1 deliberate Manufacturing failure'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER p1b1_test_fail_manufacturing_item BEFORE INSERT ON public.checklist_manufaktur_items
FOR EACH ROW EXECUTE FUNCTION public.p1b1_test_fail_manufacturing_item();
INSERT INTO public.checklist_manufaktur_bank_items(id,bagian,nomor,item_pemeriksaan,status)
VALUES('70000000-0000-4000-8000-000000000014','P1B1 Failure','M-FAIL','P1B1_FORCE_MFG_FAIL','Aktif');
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
DO $$ DECLARE v_failed boolean:=false; BEGIN
  BEGIN PERFORM public.create_manufacturing_checklist_from_row('50000000-0000-4000-8000-000000000017');
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='P1B1_TEST_UNEXPECTED_MFG_SUCCESS' THEN RAISE; END IF;
    v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Manufacturing failure trigger did not fire'; END IF;
END $$;
RESET ROLE;
DROP TRIGGER p1b1_test_fail_manufacturing_item ON public.checklist_manufaktur_items;
DROP FUNCTION public.p1b1_test_fail_manufacturing_item();
DELETE FROM public.checklist_manufaktur_bank_items WHERE id='70000000-0000-4000-8000-000000000014';
DO $$ BEGIN
  IF EXISTS(SELECT 1 FROM public.checklist_manufaktur_shift WHERE row_id='50000000-0000-4000-8000-000000000017')
    OR EXISTS(SELECT 1 FROM public.checklist_manufaktur_items i JOIN public.checklist_manufaktur_shift c ON c.id=i.checklist_id WHERE c.row_id='50000000-0000-4000-8000-000000000017') THEN
    RAISE EXCEPTION 'Failed Manufacturing initialization left partial rows';
  END IF;
END $$;

-- Product template hierarchy, process/status routing, source fidelity and atomic cloning.
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
INSERT INTO public.checklist_produk_bank_templates(id,proses_id,nama,versi,status) VALUES
 ('51000000-0000-4000-8000-000000000011','10000000-0000-4000-8000-000000000012','P1B1 Main Template','v1','Aktif'),
 ('51000000-0000-4000-8000-000000000012','10000000-0000-4000-8000-000000000011','P1B1 Wrong Process Template','v1','Aktif'),
 ('51000000-0000-4000-8000-000000000013','10000000-0000-4000-8000-000000000012','P1B1 Inactive Template','v1','Nonaktif'),
 ('51000000-0000-4000-8000-000000000014','10000000-0000-4000-8000-000000000012','P1B1 Null Version Template',NULL,'Aktif'),
 ('51000000-0000-4000-8000-000000000015','10000000-0000-4000-8000-000000000012','P1B1 Concurrent Template','v2','Aktif'),
 ('51000000-0000-4000-8000-000000000016','10000000-0000-4000-8000-000000000012','P1B1 Failure Template','v3','Aktif');
INSERT INTO public.checklist_produk_bank_phases(id,template_id,nama_fase,nama_proses,inspection_result_chart,no_inspection_standard,urutan_tampil) VALUES
 ('52000000-0000-4000-8000-000000000011','51000000-0000-4000-8000-000000000011','P1B1 Blank Source Phase',NULL,NULL,NULL,1),
 ('52000000-0000-4000-8000-000000000012','51000000-0000-4000-8000-000000000011','P1B1 Populated Phase','P1B1 Process Procedure',true,'Standard v1',2),
 ('52000000-0000-4000-8000-000000000013','51000000-0000-4000-8000-000000000011','P1B1 False Chart Phase',NULL,false,NULL,3),
 ('52000000-0000-4000-8000-000000000015','51000000-0000-4000-8000-000000000015','P1B1 Concurrent Phase',NULL,NULL,NULL,1),
 ('52000000-0000-4000-8000-000000000016','51000000-0000-4000-8000-000000000016','P1B1 Failure Phase',NULL,NULL,NULL,1);
INSERT INTO public.checklist_produk_bank_categories(id,phase_id,nama_kategori,guidance,alat_pemeriksaan,standar_kriteria,sample_requirement_text,sample_count,sample_unit,urutan_tampil) VALUES
 ('53000000-0000-4000-8000-000000000011','52000000-0000-4000-8000-000000000011','P1B1 Visual Category','Guidance remains separate','Caliper','Visual standard','5 Label',5,'Label',1),
 ('53000000-0000-4000-8000-000000000012','52000000-0000-4000-8000-000000000011','P1B1 Guidance Only','Category guidance only',NULL,NULL,NULL,NULL,NULL,2),
 ('53000000-0000-4000-8000-000000000013','52000000-0000-4000-8000-000000000011','P1B1 Ambiguous Sample','No parsed fallback',NULL,NULL,NULL,NULL,NULL,3),
 ('53000000-0000-4000-8000-000000000015','52000000-0000-4000-8000-000000000015','P1B1 Concurrent Category',NULL,NULL,NULL,NULL,NULL,NULL,1),
 ('53000000-0000-4000-8000-000000000016','52000000-0000-4000-8000-000000000016','P1B1 Failure Category',NULL,NULL,NULL,NULL,NULL,NULL,1);
INSERT INTO public.checklist_produk_bank_items(id,category_id,item_pemeriksaan,sample_requirement_text,sample_count,sample_unit,urutan_tampil) VALUES
 ('54000000-0000-4000-8000-000000000011','53000000-0000-4000-8000-000000000011','P1B1 item one','1 pcs',1,'pcs',1),
 ('54000000-0000-4000-8000-000000000012','53000000-0000-4000-8000-000000000011','P1B1 item two','1 pce',1,'pce',2),
 ('54000000-0000-4000-8000-000000000013','53000000-0000-4000-8000-000000000011','P1B1 item three','5 Label',5,'Label',3),
 ('54000000-0000-4000-8000-000000000014','53000000-0000-4000-8000-000000000011','P1B1 item four','5 Bucket',5,'Bucket',4),
 ('54000000-0000-4000-8000-000000000015','53000000-0000-4000-8000-000000000011','P1B1 item five','5 pcs',5,'pcs',5),
 ('54000000-0000-4000-8000-000000000016','53000000-0000-4000-8000-000000000011','P1B1 inherited item',NULL,NULL,NULL,6),
 ('54000000-0000-4000-8000-000000000019','53000000-0000-4000-8000-000000000013','P1B1 ambiguous item','1 pcs / 1 pce',NULL,NULL,7),
 ('54000000-0000-4000-8000-000000000017','53000000-0000-4000-8000-000000000015','P1B1 concurrent item',NULL,NULL,NULL,1),
 ('54000000-0000-4000-8000-000000000018','53000000-0000-4000-8000-000000000016','P1B1_FORCE_PRODUCT_FAIL',NULL,NULL,NULL,1);
DO $$ DECLARE v_id uuid; v_failed boolean:=false; BEGIN
  BEGIN PERFORM public.create_product_checklist_from_template('50000000-0000-4000-8000-000000000014','51000000-0000-4000-8000-000000000012');
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM NOT LIKE 'Template Produk tidak aktif atau tidak sesuai proses%' THEN RAISE; END IF;
    v_failed:=true;
  END;
  IF NOT v_failed OR EXISTS(SELECT 1 FROM public.checklist_produk WHERE row_id='50000000-0000-4000-8000-000000000014') THEN RAISE EXCEPTION 'Cross-process Product template was accepted'; END IF;
  v_failed:=false;
  BEGIN PERFORM public.create_product_checklist_from_template('50000000-0000-4000-8000-000000000014','51000000-0000-4000-8000-000000000013');
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM NOT LIKE 'Template Produk tidak aktif atau tidak sesuai proses%' THEN RAISE; END IF;
    v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Inactive Product template was accepted'; END IF;
  v_id:=public.create_product_checklist_from_template('50000000-0000-4000-8000-000000000014','51000000-0000-4000-8000-000000000011');
  IF v_id IS NULL THEN RAISE EXCEPTION 'Active matching Product template did not clone'; END IF;
  IF public.create_product_checklist_from_template('50000000-0000-4000-8000-000000000014','51000000-0000-4000-8000-000000000011') IS DISTINCT FROM v_id THEN RAISE EXCEPTION 'Repeated clone returned a different checklist'; END IF;
  IF (SELECT count(*) FROM public.checklist_produk_fase WHERE checklist_produk_id=v_id)<>3 THEN RAISE EXCEPTION 'Product phase hierarchy was not cloned in full'; END IF;
  IF (SELECT count(*) FROM public.checklist_produk_categories c JOIN public.checklist_produk_fase f ON f.id=c.fase_id WHERE f.checklist_produk_id=v_id)<>3 THEN RAISE EXCEPTION 'Category guidance snapshots were not cloned separately'; END IF;
  IF (SELECT count(*) FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id WHERE f.checklist_produk_id=v_id)<>7 THEN RAISE EXCEPTION 'Only template item rows should create executable audit items'; END IF;
  IF EXISTS(SELECT 1 FROM public.checklist_produk_categories c JOIN public.checklist_produk_fase f ON f.id=c.fase_id WHERE f.checklist_produk_id=v_id AND c.guidance_snapshot='Category guidance only'
    AND EXISTS(SELECT 1 FROM public.checklist_produk_items i WHERE i.category_snapshot_id=c.id)) THEN RAISE EXCEPTION 'Category guidance generated an executable item'; END IF;
  IF (SELECT bank_template_version_snapshot FROM public.checklist_produk WHERE id=v_id)<>'v1' THEN RAISE EXCEPTION 'Template version snapshot changed'; END IF;
  IF EXISTS(SELECT 1 FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id WHERE f.checklist_produk_id=v_id AND (i.judgment IS NOT NULL OR i.hasil_pemeriksaan IS NOT NULL OR i.jumlah_sampel IS NOT NULL)) THEN RAISE EXCEPTION 'Clone changed existing Product execution defaults'; END IF;
END $$;
SELECT public.create_product_checklist_from_template('50000000-0000-4000-8000-000000000015','51000000-0000-4000-8000-000000000014');
DO $$ BEGIN
  IF EXISTS(SELECT 1 FROM public.checklist_produk WHERE row_id='50000000-0000-4000-8000-000000000015' AND bank_template_version_snapshot IS NOT NULL) THEN RAISE EXCEPTION 'NULL template version was not preserved'; END IF;
END $$;
RESET ROLE;
DO $$ DECLARE v_count integer; v_text text; v_count_num numeric; v_unit text; BEGIN
  SELECT count(*) INTO v_count FROM public.checklist_produk_fase f JOIN public.checklist_produk c ON c.id=f.checklist_produk_id
  WHERE c.row_id='50000000-0000-4000-8000-000000000014' AND f.nama_proses IS NULL
    AND ((f.nama_fase='P1B1 Blank Source Phase' AND f.inspection_result_chart_snapshot IS NULL AND f.no_inspection_standard_snapshot IS NULL)
      OR (f.nama_fase='P1B1 False Chart Phase' AND f.inspection_result_chart_snapshot=false AND f.no_inspection_standard_snapshot IS NULL));
  IF v_count<>2 THEN RAISE EXCEPTION 'NULL/false Product phase values were conflated'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.checklist_produk_fase f JOIN public.checklist_produk c ON c.id=f.checklist_produk_id
    WHERE c.row_id='50000000-0000-4000-8000-000000000014' AND f.nama_fase='P1B1 Populated Phase'
      AND f.inspection_result_chart_snapshot=true AND f.no_inspection_standard_snapshot='Standard v1') THEN RAISE EXCEPTION 'Populated Product phase snapshots were lost'; END IF;
  SELECT i.sample_requirement_text,i.sample_count,i.sample_unit INTO v_text,v_count_num,v_unit
  FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id
  WHERE c.row_id='50000000-0000-4000-8000-000000000014' AND i.bank_item_id='54000000-0000-4000-8000-000000000016';
  IF (v_text,v_count_num,v_unit) IS DISTINCT FROM ('5 Label'::text,5::numeric,'Label'::text) THEN RAISE EXCEPTION 'Category sample fallback was not copied exactly: %, %, %',v_text,v_count_num,v_unit; END IF;
  IF (SELECT array_agg(i.sample_requirement_text ORDER BY i.urutan_tampil) FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000014')
      IS DISTINCT FROM ARRAY['1 pcs','1 pce','5 Label','5 Bucket','5 pcs','5 Label','1 pcs / 1 pce'] THEN RAISE EXCEPTION 'Raw sample source wording was normalized or changed'; END IF;
  IF (SELECT array_agg(COALESCE(i.sample_count::text,'NULL')||':'||COALESCE(i.sample_unit,'NULL') ORDER BY i.urutan_tampil) FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000014')
      IS DISTINCT FROM ARRAY['1:pcs','1:pce','5:Label','5:Bucket','5:pcs','5:Label','NULL:NULL'] THEN RAISE EXCEPTION 'Parsed sample count/unit was normalized, inferred, or lost'; END IF;
END $$;

-- Existing Product evidence, execution, judgement and completion behavior remains active.
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
DO $$ DECLARE v_failed boolean:=false; BEGIN
  BEGIN UPDATE public.checklist_produk SET status='Selesai' WHERE row_id='50000000-0000-4000-8000-000000000014';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM NOT LIKE 'Checklist Audit Produk tidak dapat diselesaikan%' THEN RAISE; END IF;
    v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Product checklist completed without evidence'; END IF;
END $$;
UPDATE public.checklist_produk_fase f SET dokumen_bukti='[{"path":"p1b1-disposable-evidence"}]'::jsonb
FROM public.checklist_produk c WHERE c.id=f.checklist_produk_id AND c.row_id='50000000-0000-4000-8000-000000000014';
UPDATE public.checklist_produk SET status='Selesai' WHERE row_id='50000000-0000-4000-8000-000000000014';
RESET ROLE;
DO $$ DECLARE v_blockers text[]; BEGIN
  v_blockers:=public.audit_execution_blockers('50000000-0000-4000-8000-000000000014');
  IF cardinality(v_blockers)<>14 OR EXISTS(SELECT 1 FROM unnest(v_blockers) b WHERE b LIKE '%P1B1 Guidance Only%') THEN
    RAISE EXCEPTION 'Product completion blockers should cover seven executable items only, got %',v_blockers;
  END IF;
END $$;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000012',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000012"}',true);
UPDATE public.checklist_produk_items i SET hasil_pemeriksaan='Pass',judgment='OK',jumlah_sampel=1
FROM public.checklist_produk_fase f JOIN public.checklist_produk c ON c.id=f.checklist_produk_id
WHERE i.fase_id=f.id AND c.row_id='50000000-0000-4000-8000-000000000014';
RESET ROLE;
DO $$ BEGIN
  IF cardinality(public.audit_execution_blockers('50000000-0000-4000-8000-000000000014'))<>0 THEN
    RAISE EXCEPTION 'Product audit completion blockers remained after all seven executable items were recorded';
  END IF;
END $$;

-- Product clone atomic rollback after phase/category creation.
CREATE FUNCTION public.p1b1_test_fail_product_item() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.item_pemeriksaan='P1B1_FORCE_PRODUCT_FAIL' THEN RAISE EXCEPTION 'P1B1 deliberate Product clone failure'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER p1b1_test_fail_product_item BEFORE INSERT ON public.checklist_produk_items
FOR EACH ROW EXECUTE FUNCTION public.p1b1_test_fail_product_item();
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
DO $$ DECLARE v_failed boolean:=false; BEGIN
  BEGIN PERFORM public.create_product_checklist_from_template('50000000-0000-4000-8000-000000000016','51000000-0000-4000-8000-000000000016');
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM='P1B1_TEST_UNEXPECTED_PRODUCT_SUCCESS' THEN RAISE; END IF;
    v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Product failure trigger did not fire'; END IF;
END $$;
RESET ROLE;
DROP TRIGGER p1b1_test_fail_product_item ON public.checklist_produk_items;
DROP FUNCTION public.p1b1_test_fail_product_item();
DO $$ BEGIN
  IF EXISTS(SELECT 1 FROM public.checklist_produk WHERE row_id='50000000-0000-4000-8000-000000000016')
    OR EXISTS(SELECT 1 FROM public.checklist_produk_fase f JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000016')
    OR EXISTS(SELECT 1 FROM public.checklist_produk_categories s JOIN public.checklist_produk_fase f ON f.id=s.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000016')
    OR EXISTS(SELECT 1 FROM public.checklist_produk_items i JOIN public.checklist_produk_fase f ON f.id=i.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000016') THEN
    RAISE EXCEPTION 'Failed Product clone left partial checklist hierarchy';
  END IF;
END $$;

-- Runtime RLS/RPC checks using real anon/authenticated roles and JWT identity claims.
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000012',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000012"}',true);
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
DO $$ DECLARE v_count integer; BEGIN
  SELECT count(*) INTO v_count FROM public.checklist_produk_categories s JOIN public.checklist_produk_fase f ON f.id=s.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000014';
  IF v_count<>3 THEN RAISE EXCEPTION 'Admin could not read Product category snapshots: %',v_count; END IF;
END $$;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000012',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000012"}',true);
DO $$ DECLARE v_failed boolean:=false; v_count integer; BEGIN
  BEGIN INSERT INTO public.checklist_bank_items(proses_id,proses,sub_proses,kelompok_ipo,nomor,pertanyaan_utama)
    VALUES('10000000-0000-4000-8000-000000000011','P1B1 Process A','Unauthorized','Resource','NO-ADMIN','Must fail');
    RAISE EXCEPTION 'P1B1_TEST_UNEXPECTED_BANK_WRITE';
  EXCEPTION WHEN insufficient_privilege THEN v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Non-Admin wrote System Bank data'; END IF;
  v_failed:=false;
  BEGIN INSERT INTO public.checklist_produk_bank_templates(proses_id,nama)
    VALUES('10000000-0000-4000-8000-000000000012','Unauthorized Product Template');
    RAISE EXCEPTION 'P1B1_TEST_UNEXPECTED_PRODUCT_BANK_WRITE';
  EXCEPTION WHEN insufficient_privilege THEN v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Non-Admin wrote Product Bank data'; END IF;
  SELECT count(*) INTO v_count FROM public.checklist_produk_categories s JOIN public.checklist_produk_fase f ON f.id=s.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000014';
  IF v_count<>3 THEN RAISE EXCEPTION 'Team A Auditor could not read its authorized Product category snapshots: %',v_count; END IF;
END $$;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000013',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000013"}',true);
DO $$ DECLARE v_failed boolean:=false; v_count integer; v_updated integer; BEGIN
  SELECT count(*) INTO v_count FROM public.checklist_produk_categories s JOIN public.checklist_produk_fase f ON f.id=s.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000014';
  IF v_count<>0 THEN RAISE EXCEPTION 'Auditor from another Team read Product category snapshots: %',v_count; END IF;
  UPDATE public.checklist_produk_categories s SET guidance_snapshot='Unauthorized cross-team edit'
  FROM public.checklist_produk_fase f JOIN public.checklist_produk c ON c.id=f.checklist_produk_id
  WHERE s.fase_id=f.id AND c.row_id='50000000-0000-4000-8000-000000000014';
  GET DIAGNOSTICS v_updated=ROW_COUNT;
  IF v_updated<>0 THEN RAISE EXCEPTION 'Auditor from another Team mutated Product category snapshots'; END IF;
  IF has_function_privilege(current_user,'public.finding_source_context(text,uuid)','EXECUTE') THEN RAISE EXCEPTION 'Private Finding helper is executable by authenticated'; END IF;
  v_failed:=false;
  BEGIN PERFORM * FROM public.finding_source_context('ChecklistManufakturShift','70000000-0000-4000-8000-000000000011');
  EXCEPTION WHEN insufficient_privilege THEN v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'Authenticated caller executed private Finding helper'; END IF;
END $$;
RESET ROLE;
DO $$ BEGIN
  IF EXISTS(SELECT 1 FROM public.checklist_produk_categories s JOIN public.checklist_produk_fase f ON f.id=s.fase_id JOIN public.checklist_produk c ON c.id=f.checklist_produk_id WHERE c.row_id='50000000-0000-4000-8000-000000000014' AND s.guidance_snapshot='Unauthorized cross-team edit') THEN
    RAISE EXCEPTION 'Cross-team category snapshot mutation persisted';
  END IF;
END $$;
SET LOCAL ROLE anon;
DO $$ DECLARE v_failed boolean:=false; BEGIN
  BEGIN PERFORM count(*) FROM public.checklist_produk_bank_templates;
  EXCEPTION WHEN insufficient_privilege THEN v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'anon read protected Product Bank data'; END IF;
  IF has_function_privilege(current_user,'public.create_product_checklist_from_template(uuid,uuid)','EXECUTE') THEN RAISE EXCEPTION 'anon has Product clone execute privilege'; END IF;
  v_failed:=false;
  BEGIN PERFORM public.create_product_checklist_from_template('50000000-0000-4000-8000-000000000014','51000000-0000-4000-8000-000000000011');
  EXCEPTION WHEN insufficient_privilege THEN v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'anon executed Product clone RPC'; END IF;
  v_failed:=false;
  BEGIN PERFORM * FROM public.finding_source_context('ChecklistManufakturShift','70000000-0000-4000-8000-000000000011');
  EXCEPTION WHEN insufficient_privilege THEN v_failed:=true;
  END;
  IF NOT v_failed THEN RAISE EXCEPTION 'anon executed private Finding helper'; END IF;
END $$;
RESET ROLE;
DO $$ BEGIN
  IF NOT has_function_privilege('authenticated','public.create_product_checklist_from_template(uuid,uuid)','EXECUTE')
     OR has_function_privilege('anon','public.create_product_checklist_from_template(uuid,uuid)','EXECUTE') THEN RAISE EXCEPTION 'Product clone execute grants are not intentional'; END IF;
  IF NOT has_function_privilege('authenticated','public.create_manufacturing_checklist_from_row(uuid)','EXECUTE')
     OR has_function_privilege('anon','public.create_manufacturing_checklist_from_row(uuid)','EXECUTE') THEN RAISE EXCEPTION 'Manufacturing initializer execute grants are not intentional'; END IF;
  IF NOT has_function_privilege('anon','public.audit_execution_blockers(uuid)','EXECUTE') OR NOT has_function_privilege('authenticated','public.audit_execution_blockers(uuid)','EXECUTE') THEN RAISE EXCEPTION 'Audit blocker RPC grants changed unexpectedly'; END IF;
  IF (SELECT prosecdef FROM pg_proc WHERE oid='public.create_product_checklist_from_template(uuid,uuid)'::regprocedure)
     OR (SELECT prosecdef FROM pg_proc WHERE oid='public.create_manufacturing_checklist_from_row(uuid)'::regprocedure) THEN RAISE EXCEPTION 'Invoker/definer security model changed'; END IF;
END $$;

-- Clean out injected failure source before committing; concurrency uses the remaining row/template.
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000011',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"40000000-0000-4000-8000-000000000011"}',true);
UPDATE public.checklist_produk_bank_templates SET status='Aktif' WHERE id='51000000-0000-4000-8000-000000000015';
RESET ROLE;
DO $$ BEGIN RAISE NOTICE 'P1B1 behavioral SQL assertions passed; fixture rows remain for the separate concurrency test and cleanup.'; END $$;
COMMIT;
