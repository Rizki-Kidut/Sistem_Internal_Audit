-- Focused reproduction for P1B.1.1. Run only against the disposable local P1B database.
-- Uses a superuser invocation intentionally so this isolates blocker query semantics
-- from request identity and RLS. The QA row and locked Team still satisfy normal DB guards.
BEGIN;
INSERT INTO public.proses(id,nama_proses,kode_proses) VALUES
 ('91000000-0000-4000-8000-000000000001','P1B1.1 Process','P1B11');
INSERT INTO public.audit_plans(id,tahun,tanggal_berlaku,kode_dokumen) VALUES
 ('92000000-0000-4000-8000-000000000001',2196,'2196-01-01','P1B1.1-PLAN');
INSERT INTO public.audit_programs(id,plan_id,jenis_ronde,tahun,tanggal_dibuat) VALUES
 ('93000000-0000-4000-8000-000000000001','92000000-0000-4000-8000-000000000001','Berkala',2196,'2196-01-01');
INSERT INTO public.audit_instructions(id,program_id,tahun_fiskal,tujuan_audit) VALUES
 ('94000000-0000-4000-8000-000000000001','93000000-0000-4000-8000-000000000001',2196,'P1B1.1 blocker diagnosis');
INSERT INTO public.auditors(id,nama,tanggal_berlaku,status) VALUES
 ('95000000-0000-4000-8000-000000000001','P1B1.1 Auditor','2199-01-01','Aktif');
INSERT INTO public.audit_team_masters(id,kode_tim,nama_tim,plan_id,status) VALUES
 ('96000000-0000-4000-8000-000000000001','P1B11-TEAM','P1B1.1 Team','92000000-0000-4000-8000-000000000001','Aktif');
INSERT INTO public.audit_team_master_members(team_id,auditor_id,peran,is_team_leader) VALUES
 ('96000000-0000-4000-8000-000000000001','95000000-0000-4000-8000-000000000001','Lead',true);
SELECT public.lock_audit_team_master('96000000-0000-4000-8000-000000000001');
INSERT INTO public.audit_instruction_rows(
 id,instruction_id,kode_audit,team_master_id,proses_id,tipe_baris,
 tanggal_pelaksanaan_audit,nama_auditor_produk,kualifikasi
) VALUES (
 '97000000-0000-4000-8000-000000000001','94000000-0000-4000-8000-000000000001',
 'QA-921101','96000000-0000-4000-8000-000000000001',
 '91000000-0000-4000-8000-000000000001','AuditManufaktur','2196-01-01',NULL,NULL
);
INSERT INTO auth.users(id,aud,role,email,created_at,updated_at,raw_app_meta_data,raw_user_meta_data) VALUES
 ('99000000-0000-4000-8000-000000000001','authenticated','authenticated','p1b11-admin@example.invalid',now(),now(),'{}','{}');
INSERT INTO public.user_profiles(id,display_name,identity_type,status) VALUES
 ('99000000-0000-4000-8000-000000000001','P1B1.1 Admin','ADMIN','Aktif');
INSERT INTO public.checklist_manufaktur_bank_items(
 id,bagian,target_audience,nomor,klausul,item_pemeriksaan,urutan_tampil,status
) VALUES
 ('98000000-0000-4000-8000-000000000001','P1B1.1 Section','Operator','B-01','Clause original','Original checklist line one',1,'Aktif'),
 ('98000000-0000-4000-8000-000000000002','P1B1.1 Section','Operator','B-02','Clause before relink','Second source item',2,'Aktif'),
 ('98000000-0000-4000-8000-000000000003','P1B1.1 Section','Operator','M-03','Clause Inactive','Inactive shared item',3,'Nonaktif');
INSERT INTO public.checklist_manufaktur_shift(
 row_id,kode_audit,jenis_checklist,nama_seksi,manager_proses_line_leader,
 tanggal_audit,auditor,status,kode_dokumen
) VALUES (
 '97000000-0000-4000-8000-000000000001','QA-921101','[]'::jsonb,
 NULL,NULL,'2196-01-01','[]'::jsonb,'Draft','Q-120-ISE-001-FORM-007'
) RETURNING id AS checklist_id \gset
INSERT INTO public.checklist_manufaktur_items(checklist_id,bank_item_id,urutan_tampil)
VALUES (:'checklist_id'::uuid,'98000000-0000-4000-8000-000000000001',1)
RETURNING id AS original_item_id \gset
INSERT INTO public.checklist_manufaktur_items(checklist_id,bank_item_id,urutan_tampil)
VALUES (:'checklist_id'::uuid,'98000000-0000-4000-8000-000000000002',2)
RETURNING id AS target_item_id \gset
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','99000000-0000-4000-8000-000000000001',true);
SELECT set_config('request.jwt.claims','{"role":"authenticated","sub":"99000000-0000-4000-8000-000000000001"}',true);
UPDATE public.checklist_manufaktur_bank_items SET status='Aktif'
WHERE id='98000000-0000-4000-8000-000000000003';
UPDATE public.checklist_manufaktur_items SET bank_item_id='98000000-0000-4000-8000-000000000003'
WHERE id=:'target_item_id'::uuid;
UPDATE public.checklist_manufaktur_bank_items
SET item_pemeriksaan='Changed current bank wording 3',klausul='Clause Changed Current Bank 3'
WHERE id='98000000-0000-4000-8000-000000000003';
UPDATE public.checklist_manufaktur_items SET bank_item_id=NULL
WHERE id=:'target_item_id'::uuid;
UPDATE public.checklist_manufaktur_bank_items
SET item_pemeriksaan='Changed current bank wording 1',klausul='Clause Changed Current Bank 1'
WHERE id='98000000-0000-4000-8000-000000000001';
RESET ROLE;
DO $$
DECLARE v_snapshot text; v_reference text; v_blockers text[]; v_item uuid; v_judgement text; v_observation text;
BEGIN
 SELECT id,item_pemeriksaan_snapshot INTO v_item,v_snapshot
 FROM public.checklist_manufaktur_items
 WHERE checklist_id=(SELECT id FROM public.checklist_manufaktur_shift
   WHERE row_id='97000000-0000-4000-8000-000000000001')
   AND nomor_snapshot='M-03';
 IF v_snapshot IS DISTINCT FROM 'Inactive shared item' THEN
   RAISE EXCEPTION 'Fixture did not capture expected source label: %',v_snapshot;
 END IF;
 SELECT reference_suggestion INTO v_reference
 FROM public.finding_source_context('ChecklistManufakturShift',v_item);
 IF v_reference IS DISTINCT FROM 'Clause Inactive' THEN
   RAISE EXCEPTION 'Finding source did not read clause snapshot: %',v_reference;
 END IF;
 v_blockers:=public.audit_execution_blockers('97000000-0000-4000-8000-000000000001');
 v_judgement:=format('Audit belum dapat diselesaikan. Item Manufaktur/Shift %L belum memiliki Judgement.',v_snapshot);
 v_observation:=format('Audit belum dapat diselesaikan. Item Manufaktur/Shift %L belum memiliki Hasil Pengamatan.',v_snapshot);
 IF cardinality(v_blockers)<>5 OR NOT (v_judgement=ANY(v_blockers)) OR NOT (v_observation=ANY(v_blockers))
   OR NOT (format('Audit belum dapat diselesaikan. Item Manufaktur/Shift %L belum memiliki Judgement.','Original checklist line one')=ANY(v_blockers))
   OR EXISTS(SELECT 1 FROM unnest(v_blockers) b WHERE b LIKE '%Changed current bank wording%') THEN
   RAISE EXCEPTION 'Focused blocker/snapshot regression failed: %',v_blockers;
 END IF;
END $$;
SELECT 'instruction_row_id=97000000-0000-4000-8000-000000000001' AS context
UNION ALL SELECT 'checklist_id='||:'checklist_id'::text
UNION ALL SELECT 'original_linked_item_id='||:'original_item_id'::text
UNION ALL SELECT 'target_snapshot_item_id='||:'target_item_id'::text
UNION ALL SELECT 'expected_snapshot_label='||i.item_pemeriksaan_snapshot
FROM public.checklist_manufaktur_items i WHERE i.id=:'target_item_id'::uuid
UNION ALL SELECT 'blocker_count='||cardinality(public.audit_execution_blockers('97000000-0000-4000-8000-000000000001'))::text
UNION ALL SELECT 'blockers='||public.audit_execution_blockers('97000000-0000-4000-8000-000000000001')::text;
ROLLBACK;
