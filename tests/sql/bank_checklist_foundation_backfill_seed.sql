-- Disposable P1B.1 fixture: run after the 66 P1A2 baseline migrations and before P1B.
-- All identifiers/text are synthetic and must only be used in an isolated local database.
BEGIN;

INSERT INTO public.proses(id,nama_proses,kode_proses) VALUES
  ('10000000-0000-4000-8000-000000000001','P1B1 Exact Unique','P1B1-EXACT'),
  ('10000000-0000-4000-8000-000000000002','P1B1 Duplicate Name','P1B1-DUP-A'),
  ('10000000-0000-4000-8000-000000000003','P1B1 Duplicate Name','P1B1-DUP-B');

INSERT INTO public.checklist_bank_items(id,proses,sub_proses,kelompok_ipo,nomor,pertanyaan_utama) VALUES
  ('60000000-0000-4000-8000-000000000001','P1B1 Exact Unique','Legacy','Input Proses','1','Exact unique legacy match'),
  ('60000000-0000-4000-8000-000000000002','P1B1 No Match','Legacy','Method Proses','2','Unmatched legacy row'),
  ('60000000-0000-4000-8000-000000000003','P1B1 Duplicate Name','Legacy','Output Proses','3','Ambiguous legacy row');

INSERT INTO public.audit_plans(id,tahun,tanggal_berlaku,kode_dokumen) VALUES
  ('10000000-0000-4000-8000-000000000004',2098,'2098-01-01','P1B1-PLAN');
INSERT INTO public.audit_programs(id,plan_id,jenis_ronde,tahun,tanggal_dibuat) VALUES
  ('21000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000004','Berkala',2098,'2098-01-01');
INSERT INTO public.auditors(id,nama,tanggal_berlaku,status) VALUES
  ('12000000-0000-4000-8000-000000000001','P1B1 Backfill Lead','2098-01-01','Aktif');
-- P1A2 baseline defect: its deferred shared validator reads OLD.team_id on the
-- audit_team_masters trigger. Disable only this redundant header trigger while
-- seeding; member-level and active-team constraints still validate one Lead.
ALTER TABLE public.audit_team_masters DISABLE TRIGGER trg_validate_team_header_responsibilities;
INSERT INTO public.audit_team_masters(id,kode_tim,nama_tim,plan_id,status,is_locked,locked_at) VALUES
  ('11000000-0000-4000-8000-000000000001','P1B1-T1','P1B1 Backfill Team','10000000-0000-4000-8000-000000000004','Aktif',false,NULL);
INSERT INTO public.audit_team_master_members(team_id,auditor_id,peran,is_team_leader) VALUES
  ('11000000-0000-4000-8000-000000000001','12000000-0000-4000-8000-000000000001','Lead',true);
SELECT public.lock_audit_team_master('11000000-0000-4000-8000-000000000001');
INSERT INTO public.audit_instructions(id,program_id,tahun_fiskal,tujuan_audit) VALUES
  ('20000000-0000-4000-8000-000000000001','21000000-0000-4000-8000-000000000001',2098,'P1B1 synthetic backfill fixture');

INSERT INTO public.audit_instruction_rows(id,instruction_id,kode_audit,team_master_id,proses_id,tipe_baris,tanggal_pelaksanaan_audit) VALUES
  ('30000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','QA-910001','11000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','AuditManufaktur','2098-01-01'),
  ('30000000-0000-4000-8000-000000000002','20000000-0000-4000-8000-000000000001','QA-910002','11000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','AuditProduk','2098-01-01');

INSERT INTO public.checklist_manufaktur_bank_items(id,bagian,nomor,klausul,item_pemeriksaan) VALUES
  ('70000000-0000-4000-8000-000000000001','P1B1 Legacy Section','L-1','Legacy Clause','Legacy wording available only from current bank');
INSERT INTO public.checklist_manufaktur_shift(id,row_id,kode_audit) VALUES
  ('40000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001','QA-910001');
INSERT INTO public.checklist_manufaktur_items(id,checklist_id,bank_item_id) VALUES
  ('80000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000001','70000000-0000-4000-8000-000000000001');

INSERT INTO public.checklist_produk(id,row_id,kode_audit) VALUES
  ('40000000-0000-4000-8000-000000000002','30000000-0000-4000-8000-000000000002','QA-910002');
INSERT INTO public.checklist_produk_fase(id,checklist_produk_id,nama_fase,nama_proses,inspection_result_chart,no_inspection_standard,urutan_tampil) VALUES
  ('50000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000002','P1B1 Phase Populated','P1B1 Process',true,'P1B1 Standard v1',1),
  ('50000000-0000-4000-8000-000000000002','40000000-0000-4000-8000-000000000002','P1B1 Phase Blank',NULL,false,NULL,2);
INSERT INTO public.checklist_produk_items(id,fase_id,item_pemeriksaan) VALUES
  ('80000000-0000-4000-8000-000000000002','50000000-0000-4000-8000-000000000001','P1B1 legacy product item');

COMMIT;
ALTER TABLE public.audit_team_masters ENABLE TRIGGER trg_validate_team_header_responsibilities;
