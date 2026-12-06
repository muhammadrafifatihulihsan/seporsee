-- Fixture ringkas dokumen RAG terkurasi agar pencarian pengetahuan langsung bekerja di lokal & CI.
INSERT INTO seporsee.knowledge_documents (id, slug, title, publisher, reference_url, license_note, language)
VALUES (
  '30000000-0000-4000-8000-000000000001',
  'pedoman-gizi-seimbang-ringkas',
  'Ringkasan Pedoman Gizi Seimbang & Label Pangan (Sampel Terkurasi)',
  'Kementerian Kesehatan RI / BPOM (Ringkasan Sampel)',
  'https://peraturan.bpk.go.id',
  'Ringkasan edukatif sintetis untuk pengujian lokal dan CI.',
  'id'
)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO seporsee.knowledge_versions (
  id, document_id, version_label, sha256, page_count, readable_page_count,
  status, review_notes, reviewed_at, published_at
)
VALUES (
  '31000000-0000-4000-8000-000000000001',
  '30000000-0000-4000-8000-000000000001',
  '2026.1',
  decode('0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20', 'hex'),
  2,
  2,
  'published',
  'Fixture sampel terkurasi untuk pengujian RAG.',
  TIMESTAMPTZ '2026-01-01T00:00:00Z',
  TIMESTAMPTZ '2026-01-01T00:00:00Z'
)
ON CONFLICT (document_id, version_label) DO NOTHING;

INSERT INTO seporsee.knowledge_pages (version_id, page_number, readable, extracted_text, char_count)
VALUES
  (
    '31000000-0000-4000-8000-000000000001',
    1,
    TRUE,
    'Pedoman Gizi Seimbang menganjurkan variasi makanan pokok, lauk berprotein nabati dan hewani, sayuran, buah, pembatasan gula garam lemak, serta kecukupan air putih.',
    167
  ),
  (
    '31000000-0000-4000-8000-000000000001',
    2,
    TRUE,
    'Informasi Nilai Gizi pada label pangan kemasan mencantumkan takaran saji, jumlah sajian per kemasan, energi total, lemak total, protein, karbohidrat, gula, dan natrium.',
    169
  )
ON CONFLICT (version_id, page_number) DO NOTHING;

INSERT INTO seporsee.knowledge_chunks (id, version_id, page_number, chunk_index, citation_key, content)
VALUES
  (
    '32000000-0000-4000-8000-000000000001',
    '31000000-0000-4000-8000-000000000001',
    1,
    0,
    'pedoman-gizi-seimbang-ringkas:2026.1:p1:c0',
    'Pedoman Gizi Seimbang menganjurkan variasi makanan pokok, lauk berprotein nabati dan hewani, sayuran, buah, pembatasan gula garam lemak, serta kecukupan air putih.'
  ),
  (
    '32000000-0000-4000-8000-000000000002',
    '31000000-0000-4000-8000-000000000001',
    2,
    0,
    'pedoman-gizi-seimbang-ringkas:2026.1:p2:c0',
    'Informasi Nilai Gizi pada label pangan kemasan mencantumkan takaran saji, jumlah sajian per kemasan, energi total, lemak total, protein, karbohidrat, gula, dan natrium.'
  )
ON CONFLICT (citation_key) DO NOTHING;
