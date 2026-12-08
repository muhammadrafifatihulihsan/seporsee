-- Fixture katalog pangan sintetis bergaya TKPI untuk pengembangan dan pengujian lokal/CI.
INSERT INTO seporsee.catalog_sources (id, code, version, title, publisher, status, published_at)
VALUES
  (
    '10000000-0000-4000-8000-000000000001',
    'TKPI_2020_SAMPLE',
    '2020.1',
    'TKPI Kemenkes RI (Sampel Terkurasi)',
    'Kementerian Kesehatan RI',
    'published',
    TIMESTAMPTZ '2026-01-01T00:00:00Z'
  ),
  (
    '10000000-0000-4000-8000-000000000002',
    'TKPI_DRAFT_SAMPLE',
    '2026.0-draft',
    'Draf Katalog Belum Direview',
    'Tim Internal',
    'in_review',
    NULL
  ),
  (
    '10000000-0000-4000-8000-000000000003',
    'TKPI_OLD_REVOKED',
    '2018.0',
    'Katalog Lama Dicabut',
    'Tim Internal',
    'revoked',
    TIMESTAMPTZ '2025-01-01T00:00:00Z'
  )
ON CONFLICT (code, version) DO NOTHING;

INSERT INTO seporsee.food_catalog_items (
  id, source_id, food_code, name, aliases, search_aliases, preparation,
  basis_grams, edible_portion_ratio, default_serving_grams,
  energy_kcal, carbohydrate_g, protein_g, fat_g, fiber_g, sugar_g, sodium_mg,
  allergens, calculation_note
)
VALUES
  (
    '20000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000001',
    'NASI-PUTIH', 'Nasi Putih', ARRAY['nasi', 'beras kukus'], 'nasi beras kukus putih', 'steamed',
    100, 1.0, 150, 180, 39.8, 3.0, 0.3, 0.4, 0.1, 2,
    ARRAY[]::text[], 'Basis 100 g nasi matang.'
  ),
  (
    '20000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001',
    'AYAM-GORENG', 'Ayam Goreng', ARRAY['ayam paha goreng', 'ayam goreng tepung'], 'ayam paha goreng tepung', 'fried',
    100, 0.72, 100, 260, 4.5, 25.0, 16.0, 0.2, 0.0, 320,
    ARRAY[]::text[], 'Minyak goreng & kulit memengaruhi estimasi lemak.'
  ),
  (
    '20000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001',
    'AYAM-REBUS', 'Ayam Rebus', ARRAY['dada ayam rebus', 'ayam kukus'], 'dada ayam rebus kukus', 'boiled',
    100, 0.85, 100, 165, 0.0, 31.0, 3.6, 0.0, 0.0, 74,
    ARRAY[]::text[], 'Tanpa minyak goreng tambahan.'
  ),
  (
    '20000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000001',
    'TUMIS-KANGKUNG', 'Tumis Kangkung', ARRAY['kangkung tumis', 'cah kangkung'], 'kangkung tumis cah sayur', 'sauteed',
    100, 1.0, 80, 78, 6.0, 2.8, 4.8, 3.6, 1.2, 240,
    ARRAY[]::text[], 'Estimasi mencakup sedikit minyak tumis.'
  ),
  (
    '20000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000001',
    'SAMBAL-TERASI', 'Sambal Terasi', ARRAY['sambal', 'sambal bawang'], 'sambal terasi cabai', 'ready',
    100, 1.0, 15, 110, 9.0, 2.5, 7.0, 2.0, 4.0, 620,
    ARRAY['shellfish'], 'Mengandung terasi udang; kadar natrium bervariasi.'
  ),
  (
    '20000000-0000-4000-8000-000000000006', '10000000-0000-4000-8000-000000000001',
    'TEMPE-GORENG', 'Tempe Goreng', ARRAY['tempe goreng tepung', 'tempe'], 'tempe goreng kedelai', 'fried',
    100, 1.0, 60, 350, 13.5, 20.5, 24.0, 4.0, 0.8, 120,
    ARRAY['soy'], 'Serapan minyak goreng bervariasi sesuai olahan.'
  ),
  (
    '20000000-0000-4000-8000-000000000007', '10000000-0000-4000-8000-000000000001',
    'TEMPE-REBUS', 'Tempe Rebus', ARRAY['tempe kukus', 'tempe'], 'tempe rebus kukus kedelai', 'boiled',
    100, 1.0, 60, 193, 9.4, 19.0, 7.5, 4.5, 0.5, 18,
    ARRAY['soy'], 'Diolah tanpa minyak goreng.'
  ),
  (
    '20000000-0000-4000-8000-000000000008', '10000000-0000-4000-8000-000000000001',
    'TEMPE-MENTAH', 'Tempe Mentah', ARRAY['tempe kedelai mentah'], 'tempe kedelai mentah', 'raw',
    100, 1.0, 60, 201, 13.5, 20.8, 8.8, 4.5, 0.5, 9,
    ARRAY['soy'], 'Komposisi tempe kedelai mentah per 100 g.'
  ),
  (
    '20000000-0000-4000-8000-000000000009', '10000000-0000-4000-8000-000000000001',
    'TAHU-GORENG', 'Tahu Goreng', ARRAY['tahu'], 'tahu goreng kedelai', 'fried',
    100, 1.0, 60, 115, 2.5, 9.7, 8.5, 0.8, 0.3, 60,
    ARRAY['soy'], 'Berbahan dasar kedelai.'
  ),
  (
    '20000000-0000-4000-8000-000000000010', '10000000-0000-4000-8000-000000000001',
    'TELUR-DADAR', 'Telur Dadar', ARRAY['telur goreng', 'omelet'], 'telur dadar goreng omelet', 'fried',
    100, 1.0, 60, 188, 1.2, 11.4, 15.0, 0.0, 0.6, 210,
    ARRAY['egg'], 'Mengandung telur.'
  ),
  (
    '20000000-0000-4000-8000-000000000011', '10000000-0000-4000-8000-000000000001',
    'KACANG-TANAH', 'Kacang Tanah Goreng', ARRAY['kacang', 'sambal kacang'], 'kacang tanah goreng', 'fried',
    100, 1.0, 30, 564, 17.4, 25.5, 44.4, 8.0, 4.2, 150,
    ARRAY['peanut'], 'Mengandung kacang tanah.'
  ),
  (
    '20000000-0000-4000-8000-000000000012', '10000000-0000-4000-8000-000000000001',
    'UDANG-GORENG', 'Udang Goreng', ARRAY['udang'], 'udang goreng seafood', 'fried',
    100, 0.78, 80, 190, 2.0, 22.0, 10.5, 0.0, 0.0, 380,
    ARRAY['shellfish'], 'Mengandung udang.'
  ),
  (
    '20000000-0000-4000-8000-000000000013', '10000000-0000-4000-8000-000000000001',
    'PISANG-AMBON', 'Pisang Ambon', ARRAY['pisang', 'buah pisang'], 'pisang ambon buah manis', 'raw',
    100, 0.75, 100, 99, 25.8, 1.2, 0.2, 2.6, 12.2, 1,
    ARRAY[]::text[], 'Bagian dapat dimakan 75% (tanpa kulit).'
  ),
  (
    '20000000-0000-4000-8000-000000000014', '10000000-0000-4000-8000-000000000001',
    'KUE-MANIS', 'Kue Manis Cokelat', ARRAY['kue manis', 'donat', 'bolu manis'], 'kue manis cokelat donat bolu camilan', 'ready',
    100, 1.0, 75, 380, 54.0, 5.2, 16.0, 1.8, 28.0, 260,
    ARRAY['wheat', 'egg', 'milk'], 'Camilan manis dengan gula tambahan.'
  ),
  (
    '20000000-0000-4000-8000-000000000098', '10000000-0000-4000-8000-000000000002',
    'DRAFT-ONLY', 'Makanan Draf Rahasia', ARRAY['draf'], 'makanan draf rahasia', 'ready',
    100, 1.0, 100, 999, 10, 10, 10, NULL, NULL, NULL,
    ARRAY[]::text[], 'Belum direview.'
  ),
  (
    '20000000-0000-4000-8000-000000000099', '10000000-0000-4000-8000-000000000003',
    'REVOKED-ONLY', 'Makanan Dicabut', ARRAY['dicabut'], 'makanan dicabut lama', 'ready',
    100, 1.0, 100, 888, 10, 10, 10, NULL, NULL, NULL,
    ARRAY[]::text[], 'Sudah dicabut.'
  )
ON CONFLICT (source_id, food_code) DO NOTHING;
