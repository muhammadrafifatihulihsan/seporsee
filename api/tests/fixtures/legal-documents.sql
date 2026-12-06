-- Data sintetis ini hanya untuk database seporsee_test.
INSERT INTO seporsee.legal_documents (kind, version, effective_on, title, body)
VALUES
  ('terms', 'fixture-terms-old', '2000-01-01', 'Syarat Lama Uji', 'Versi sintetis yang sudah digantikan.'),
  ('terms', 'fixture-terms-current', '2001-01-01', 'Syarat dan Ketentuan Uji', 'Isi syarat dan ketentuan sintetis.'),
  ('terms', 'fixture-terms-future', '2999-01-01', 'Syarat Mendatang Uji', 'Versi sintetis yang belum berlaku.'),
  ('privacy', 'fixture-privacy-current', '2000-02-01', 'Kebijakan Privasi Uji', 'Isi kebijakan privasi sintetis.')
ON CONFLICT (kind, version) DO NOTHING;
