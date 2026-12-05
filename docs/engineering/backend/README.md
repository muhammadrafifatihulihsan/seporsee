# Panduan backend seporsee

Backend Android dirancang memakai **TypeScript, Fastify, dan PostgreSQL**. Panduan ini berlaku untuk pekerjaan backend setelah implementasi dimulai. Saat ini `api/` masih berupa server penanda. Rute bisnis, pengujian integrasi, dan target deployment di bawah adalah pekerjaan yang dilacak di OpenSpec.

| Keperluan | Acuan utama |
| --- | --- |
| Keputusan stack, batas layanan dan portabilitas | [ADR 0001](../../decisions/0001-backend-stack.md) |
| Struktur modul, Fastify, kontrak API, PostgreSQL, dan integrasi AI | [Arsitektur backend](architecture.md) |
| Login Google Android, password, OTP email, sesi, dan penghapusan akun | [Autentikasi](auth.md) |
| Foto scan, struktur penyimpanan, retensi, dan impor PDF | [Media dan dokumen](storage.md) |
| Provider gratis, pengembangan lokal, konfigurasi staging, dan deployment | [Lingkungan dan deployment](deployment.md) |
| Pengujian, code review, keamanan, dan bukti kesiapan rilis | [Verifikasi backend](quality.md) |
| Swagger, tes otomatis per operasi, dan panduan UAT manual | [Pengujian API](api-testing.md) |
| Cara agen mengambil tugas dan memilih skill | [Skill seporsee-backend](../../../.agents/skills/seporsee-backend/SKILL.md) |
| Perilaku fitur, skenario penerimaan, peta 18 layar, dan urutan tugas | [Proposal](../../../openspec/changes/plan-android-backend-prototype/proposal.md) · [Rancangan](../../../openspec/changes/plan-android-backend-prototype/design.md) · [Checklist](../../../openspec/changes/plan-android-backend-prototype/tasks.md) |

Untuk mengambil irisan kerja, baca kontrak perilaku di OpenSpec dan panduan domain yang terkait di sini. Simpan perubahan perilaku di spesifikasi, perubahan arsitektur di ADR, petunjuk operasional di panduan, dan hasil pengujian di bukti review.
