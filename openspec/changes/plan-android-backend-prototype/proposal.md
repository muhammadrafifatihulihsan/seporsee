# Proposal

## Why

Prototipe Android seporsee sudah mempunyai desain layar `00–17`. API saat ini baru menyediakan penanda kesehatan layanan. Tim membutuhkan kontrak backend yang bisa diuji dari foto sampai Riwayat dan Asisten, termasuk batas penyimpanan serta asal angka gizi.

## What Changes

- Lengkapi autentikasi email dengan OTP, Google, pemulihan akun, versi dokumen legal, onboarding, dan pengaturan Profil.
- Saring gambar di perangkat. ML Kit menjadi gerbang umum untuk foto hidangan. DeepSeek menganalisis foto hidangan yang lolos pemeriksaan. Untuk kemasan, ML Kit membaca label dan parser memeriksa tanda tabel gizi sebelum data diproses.
- Hitung gizi setelah pengguna memeriksa identitas, porsi, cara olah, atau angka label. Simpan hasil ke Riwayat melalui tindakan **Tambahkan ke Jurnal**.
- Pertahankan data jurnal di server dan di perangkat. Hapus foto dan thumbnail server 10 hari setelah tindakan simpan. Tampilkan foto lokal atau gambar pengganti dan tetap sediakan detail hasil.
- Gunakan katalog, dokumen terkurasi, dan bagian jurnal yang relevan untuk konsultasi serta perbandingan. Siapkan impor PDF internal dan evaluasi koreksi untuk perbaikan sistem.
- Cakupan mengikuti seluruh desain Android `00–17`. Web pembelajaran, CMS, monitoring pengguna melalui web, barcode katalog, dan percakapan suara tersendiri dibahas pada inisiatif lanjutan.

## Capabilities

### New Capabilities

- `account-and-profile` — Identitas, sesi, persetujuan, onboarding, preferensi, dan penghapusan akun.
- `food-and-label-scan` — Pemeriksaan input, pengenalan hidangan, OCR, konfirmasi, dan kalkulasi gizi.
- `journal-and-home` — Penyimpanan sukarela, Riwayat, Beranda, sinkronisasi, dan retensi foto.
- `nutrition-assistant` — Konsultasi, perbandingan, konteks jurnal, dan jawaban yang dapat ditelusuri.
- `nutrition-knowledge` — Impor PDF, katalog bersumber, dan penggunaan data evaluasi.

### Modified Capabilities

Belum ada kapabilitas utama OpenSpec pada saat proposal ini disusun.

## Impact

- Fastify dan TypeScript di `api/` menyediakan kontrak Android dengan PostgreSQL, SeaweedFS untuk S3 lokal dan Cloudflare R2 privat untuk production. Flutter di `app/` memiliki tanggung jawab kamera, ML Kit, kompresi, dan penyimpanan lokal.
- Google Sign-In Android menggunakan pemilih akun sistem, sedangkan Fastify memverifikasi Google ID token dan OTP email. DeepSeek dipanggil dari server. Lihat [keputusan stack](../../../docs/decisions/0001-backend-stack.md) dan [panduan backend](../../../docs/engineering/backend/README.md) untuk kontrak lingkungan.
- Proposal ini memperbarui arah PRD v1.1 untuk prototipe Android. Ketentuan yang berubah dan hubungan layar dengan modul dicatat di [rancangan](design.md).
- Swagger UI dan OpenAPI wajib. Uji otomatis, pemeriksaan keamanan yang relevan, dan bukti manual per operasi mengikuti [panduan pengujian API](../../../docs/engineering/backend/api-testing.md).
