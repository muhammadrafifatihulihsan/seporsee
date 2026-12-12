-- Catatan contoh resep seporsee. RAG hanya membaca versi setelah peninjauan operator.
INSERT INTO seporsee.knowledge_documents (id, slug, title, publisher, reference_url, license_note)
VALUES (
  '30000000-0000-4000-8000-000000000020',
  'contoh-porsi-hidangan-lokal',
  'Contoh perhitungan porsi hidangan lokal',
  'seporsee',
  'https://repository.kemkes.go.id/book/668',
  'Contoh perhitungan orisinal dari katalog seporsee berbasis TKPI. TKPI tidak menerbitkan angka baku untuk resep ini.'
);

WITH examples(page_number, content) AS (
  VALUES
    (1, 'Pecel ayam atau nasi ayam goreng dengan sambal. Contoh porsi: nasi putih matang 150 g × 180 kkal/100 g, ayam goreng 80 g bagian yang dimakan × 260 kkal/100 g, dan sambal terasi 15 g × 110 kkal/100 g. Jumlah contoh 494,5 kkal. Porsi kecil dengan nasi 100 g, ayam 60 g bagian yang dimakan, dan sambal 10 g memberi 347 kkal. Tambahan tempe goreng 40 g memberi sekitar 140 kkal. Lalapan, tahu, kerupuk, dan tambahan minyak tidak dihitung pada contoh dasar. Gunakan jenis sambal, ayam, dan berat porsi yang sebenarnya; jumlah ini bukan angka baku pecel ayam.'),
    (2, 'Nasi putih dan tempe goreng. Contoh: nasi putih matang 150 g × 180 kkal/100 g dan tempe goreng 60 g × 350 kkal/100 g, sekitar 480 kkal. Sayur, lauk lain, dan bumbu yang dimakan dihitung terpisah. Jangan memakai komposisi tempe mentah untuk tempe goreng.'),
    (3, 'Soto ayam dengan nasi putih. Contoh: soto ayam 300 g termasuk kuah dan isi × 78 kkal/100 g, ditambah nasi putih matang 100 g × 180 kkal/100 g, sekitar 414 kkal. Gunakan berat kuah yang diminum dan tambahkan kerupuk, telur atau sambal hanya jika dimakan. Komposisi kuah dan natrium berbeda antar penjual.')
), version AS (
  INSERT INTO seporsee.knowledge_versions (
    id, document_id, version_label, sha256, page_count, readable_page_count, status
  )
  SELECT '31000000-0000-4000-8000-000000000020',
    '30000000-0000-4000-8000-000000000020', '2026.1',
    sha256(convert_to(string_agg(content, E'\n' ORDER BY page_number), 'UTF8')),
    count(*), count(*), 'in_review'
  FROM examples
  RETURNING id
), pages AS (
  INSERT INTO seporsee.knowledge_pages (version_id, page_number, readable, extracted_text, char_count)
  SELECT version.id, examples.page_number, true, examples.content, length(examples.content)
  FROM version CROSS JOIN examples
  RETURNING version_id, page_number, extracted_text
)
INSERT INTO seporsee.knowledge_chunks (id, version_id, page_number, chunk_index, citation_key, content)
SELECT gen_random_uuid(), version_id, page_number, 0,
  'contoh-porsi-hidangan-lokal:2026.1:p' || page_number || ':c0', extracted_text
FROM pages;
