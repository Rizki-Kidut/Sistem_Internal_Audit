const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const migration = fs.readFileSync(path.join(root, 'supabase/migrations/20261211090000_bank_checklist_foundation.sql'), 'utf8');
const systemService = fs.readFileSync(path.join(root, 'src/services/checklistService.ts'), 'utf8');
const systemEnums = fs.readFileSync(path.join(root, 'src/lib/enums.ts'), 'utf8');

test('System bank links by process ID and legacy backfill is exact and unique-only', () => {
  assert.match(migration, /REFERENCES public\.proses\(id\) ON DELETE RESTRICT/);
  assert.match(migration, /p\.nama_proses = b\.proses[\s\S]*HAVING count\(\*\) = 1/);
  assert.match(systemService, /b\.proses_id === row\.proses_id/);
  assert.doesNotMatch(systemService, /b\.proses === prosesName/);
});

test('General Questions is allowed and displayed outside IPO stage groups', () => {
  assert.match(migration, /'Pertanyaan Umum'.*'Analisa Risiko'/);
  assert.match(systemEnums, /GENERAL: 'Pertanyaan Umum'/);
  assert.match(systemService, /candidate\.kelompok_ipo !== KELAMPOK_IPO\.GENERAL/);
  assert.match(systemService, /getGeneralChecklistItems/);
  assert.match(migration, /checklist_items ADD COLUMN IF NOT EXISTS urutan_tampil/);
});

test('Manufacturing initializer snapshots all active shared bank items for both row types', () => {
  const start = migration.indexOf('CREATE OR REPLACE FUNCTION public.create_manufacturing_checklist_from_row');
  const end = migration.indexOf('REVOKE EXECUTE ON FUNCTION public.create_manufacturing_checklist_from_row', start);
  const fn = migration.slice(start, end);
  assert.match(fn, /IN \('AuditManufaktur','AuditShift'\)/);
  assert.match(fn, /FROM public\.checklist_manufaktur_bank_items b WHERE b\.status='Aktif'/);
  assert.doesNotMatch(fn, /WHERE[^;]*proses_id/);
  for (const field of ['bagian_snapshot','target_audience_snapshot','nomor_snapshot','klausul_snapshot','item_pemeriksaan_snapshot']) assert.match(fn, new RegExp(field));
  assert.match(migration, /NEW\.bank_item_id IS NOT DISTINCT FROM OLD\.bank_item_id[\s\S]*OLD\.item_pemeriksaan_snapshot/);
  assert.match(migration, /ON DELETE SET NULL and explicit unlinking must not erase[\s\S]*OLD\.item_pemeriksaan_snapshot/);
  assert.match(migration, /source_worksheets text\[\] NOT NULL DEFAULT '\{\}'/);
});

test('Product clone enforces process routing and category guidance does not create executable items', () => {
  const fn = migration.slice(migration.indexOf('CREATE OR REPLACE FUNCTION public.create_product_checklist_from_template'), migration.indexOf('REVOKE ALL ON FUNCTION public.create_product_checklist_from_template'));
  assert.match(fn, /status='Aktif' AND proses_id=v_row\.proses_id/);
  assert.match(fn, /INSERT INTO public\.checklist_produk_categories/);
  assert.match(fn, /FROM public\.checklist_produk_bank_items WHERE category_id=v_category\.id/);
  assert.doesNotMatch(fn, /INSERT INTO public\.checklist_produk_items[\s\S]*FROM public\.checklist_produk_bank_categories/);
  assert.match(migration, /sample_requirement_text text/);
});

test('Product Bank writes are Admin-only and anonymous grants are removed', () => {
  assert.match(migration, /USING \(public\.is_admin_identity\(\)\) WITH CHECK \(public\.is_admin_identity\(\)\)/);
  assert.match(migration, /FROM anon,PUBLIC/);
  assert.match(migration, /REVOKE ALL ON FUNCTION public\.create_product_checklist_from_template\(uuid,uuid\) FROM PUBLIC,anon/);
});

test('Manufacturing report and completion contexts use captured audit values', () => {
  assert.match(migration, /i\.hasil_pengamatan,i\.klausul_snapshot/);
  assert.match(migration, /COALESCE\(i\.item_pemeriksaan_snapshot,i\.no_proses_dicek,'Tanpa nama'\)/);
  const finding = fs.readFileSync(path.join(root, 'src/services/findingService.ts'), 'utf8');
  assert.match(finding, /nomor_snapshot,item_pemeriksaan_snapshot,klausul_snapshot/);
  assert.doesNotMatch(finding, /bank_item:checklist_manufaktur_bank_items/);
});
