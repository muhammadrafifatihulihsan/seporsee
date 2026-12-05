# Tasks

Baca [proposal](proposal.md), [keputusan teknis dan peta layar](design.md), serta spesifikasi yang terkait sebelum mengambil tugas. Daftar ini mencakup pekerjaan implementasi setelah ada permintaan terpisah. Setiap irisan memperbarui Swagger/OpenAPI, tes otomatis dan keamanan, serta bukti manual per operasi. Pisahkan tanggung jawab route, use case, dan adapter sesuai [struktur modul](../../../docs/engineering/backend/architecture.md#fastify-dan-batas-modul).

## 1. Fondasi dan akun

- [ ] 1.1 Siapkan factory Fastify, driver PostgreSQL, migrasi awal, format galat, dan Swagger/OpenAPI. Uji kompatibilitas `GET /health`, akses `/docs` dan `/docs/json`, proteksi docs production, serta validasi kontrak, request, dan galat.
- [ ] 1.2 Sediakan dokumen legal berversi dan bukti persetujuan. Uji bahwa versi yang ditampilkan bisa dibuka sebelum masuk dan versi yang diterima tercatat ketika akun dibuat.
- [ ] 1.3 Buat irisan daftar email, password, dan pengiriman OTP ke alamat pendaftaran. Uji OTP sekali pakai, ganti alamat, resend, pembatasan percobaan, kegagalan provider, dan penerimaan email di Mailpit.
- [ ] 1.4 Tambahkan pemilih akun Google Android serta penautan akun. Uji token salah audiens atau kedaluwarsa, replay, pembatalan pemilih akun, benturan alamat, dan jalur Google tanpa OTP email seporsee.
- [ ] 1.5 Tambahkan pemulihan sandi, pembaruan dan pencabutan sesi. Uji pemulihan sekali pakai, login ulang, keluar, dan sesi yang telah dicabut.
- [ ] 1.6 Sambungkan onboarding dan Profil dasar. Uji fokus jamak, langkah yang dilewati, alergi bebas, status Tidak ada, preferensi penjelasan, dan sakelar ringkasan.
- [ ] 1.7 Siapkan PostgreSQL, SeaweedFS S3 lokal di volume development uploads, dan Mailpit. Uji startup, isolasi volume test, bucket privat, operasi S3 yang dipakai, dan penerimaan email lokal.
- [ ] 1.8 Tambahkan CI untuk lint/typecheck, unit, kontrak OpenAPI, integrasi lokal, secret scan, dan pemeriksaan dependensi. Buktikan validasi kontrak dan laporan cakupan operasi mendeteksi rute yang belum didokumentasikan atau diuji.

**Checkpoint.** Layar 01–09 dapat menyelesaikan daftar, masuk, dan onboarding. Verifikasi kondisi akun terlambat diverifikasi, koneksi gagal, dan persetujuan legal sesuai versi.

## 2. Scan hidangan dan label

- [ ] 2.1 Siapkan katalog kecil dan fixture kalkulasi dari data yang diperiksa. Uji kesesuaian cara olah dan basis, nilai kosong, campuran beberapa bahan, serta versi sumber.
- [ ] 2.2 Hubungkan kamera, galeri, izin, flash, pemeriksaan ML Kit di perangkat, dan status deteksi. Uji foto tanpa makanan, piring campuran, kemasan depan, label, dan pemeriksaan yang belum siap.
- [ ] 2.3 Pisahkan resize/kompresi hidangan dari crop/OCR label dan siapkan penerimaan foto sementara di server. Uji metadata lokasi, dimensi, batas berkas, keamanan akun, foto ulang, dan pembersihan draft.
- [ ] 2.4 Hubungkan adapter vision DeepSeek untuk foto hidangan yang lolos gerbang. Uji kandidat jamak, hasil tak dapat dipakai, penyedia gagal, koreksi pengguna, dan respons revisi yang terlambat.
- [ ] 2.5 Hitung estimasi dari versi identitas dan porsi terkonfirmasi. Uji edit porsi tanpa inferensi ulang ketika foto dan identitas tetap, tampilan energi/makro, dan rentang atau label kualitatif hanya untuk data yang didukung.
- [ ] 2.6 Sediakan dikte deskripsi opsional. Uji kontrol mikrofon, penghentian, edit transkrip, dan pemulihan ke input teks; bandingkan ASR jika dikte perangkat belum memadai.
- [ ] 2.7 Hubungkan OCR Latin dan parser tabel gizi. Uji label jelas, angka koma, satuan g/mg, iklan yang memuat kata gizi, label terpotong atau buram yang meminta foto ulang, serta perbedaan data fixture foto dan mockup.
- [ ] 2.8 Hubungkan koreksi OCR per baris/semua dan kalkulasi per sajian/kemasan. Uji 140 kkal untuk satu sajian dan 560 kkal per empat sajian, jumlah sajian tidak diketahui, dan pemisahan natrium/garam.

**Checkpoint.** Layar 12–15 berfungsi dari kamera dan galeri. Foto gagal pemeriksaan tidak mencapai DeepSeek; foto hidangan yang diterima baru dikirim saat Analisis dengan AI.

## 3. Jurnal, media, dan Beranda

- [ ] 3.1 Buat penyimpanan entri eksplisit dengan porsi konsumsi, waktu, jenis makan, versi hasil, ID simpan, dan salinan lokal. Uji bahwa scan dan Tanya AI tanpa simpan tidak masuk Riwayat serta retry menghasilkan satu entri.
- [ ] 3.2 Sinkronkan entri dan foto privat beserta tenggat 10 hari. Uji jam perangkat di masa depan, antrean offline yang lewat tenggat, akses media sebelum/sesudah tenggat, penghapusan turunan, dan kegagalan yang dicoba ulang.
- [ ] 3.3 Implementasikan Riwayat dan pembesaran foto, dengan prioritas penyimpanan lokal lalu server aktif lalu pengganti. Uji perangkat asli, perangkat kedua, akun berbeda, foto expired, serta detail masih tersedia.
- [ ] 3.4 Implementasikan operasi edit entri, keluarkan dengan Urungkan, dan hapus foto/hasil. Uji ringkasan setelah undo, konflik sinkronisasi, pembatalan, dan pembersihan file lokal saat penghapusan eksplisit.
- [ ] 3.5 Sajikan Beranda, entri terbaru, ringkasan energi/makro dan tren tujuh hari. Uji pergantian tanggal di Asia/Jakarta, kosong vs nol, nilai parsial, duplikasi lokal/server, sakelar ringkasan, dan pintasan ke alur yang benar.
- [ ] 3.6 Hubungkan konfirmasi akhir penghapusan akun dan status pekerjaan pembersihan. Uji akses ditolak setelah sesi dicabut, pembatalan sebelum konfirmasi, serta pembersihan data dan turunannya setelah kegagalan sementara.

**Checkpoint.** Layar 00, 10, 16, dan 17 mencerminkan status data yang sebenarnya. Uji sepuluh hari menggunakan jam yang dapat dikendalikan dan pastikan entri tetap tersedia saat foto server hilang.

## 4. Sumber dan Asisten

- [ ] 4.1 Buat jalur impor internal PDF, ekstraksi halaman, tinjauan, dan publikasi. Uji satu PDF sintetis, halaman tak terbaca, versi dicabut, sitasi ke halaman, dan rollback sumber aktif.
- [ ] 4.2 Hubungkan retrieval dasar dan tool baca ke katalog, label, hasil scan, serta sumber. Uji masukan berbahaya sebagai data tak tepercaya, filter kepemilikan, dan sumber yang belum diterbitkan.
- [ ] 4.3 Hubungkan mode konsultasi/perbandingan, foto, respons terstruktur, salin, serta lanjut tanya dari scan dan Riwayat. Uji tabel satuan setara, sitasi terverifikasi, foto yang sudah kedaluwarsa, respons tak sah, dan retry.
- [ ] 4.4 Tambahkan pengambilan pola jurnal berdasarkan bukti, filter alergi, dan konfirmasi atas preferensi jangka panjang dari chat. Uji data tipis, preferensi bertentangan, edit/hapus entri, perubahan alergi, dan pertanyaan umum yang tidak memerlukan jurnal.
- [ ] 4.5 Catat sinyal kualitas yang diizinkan dan jalankan benchmark pada fixture. Laporkan jumlah koreksi, keberhasilan OCR, akurasi kandidat, abstain yang tepat, sitasi, latency p50/p95, retry, token/cache hit, dan perbandingan Flash/Pro untuk kasus teks terpilih.

**Checkpoint.** Layar 11 dan tombol Tanya AI di layar hasil/Riwayat memperoleh konteks yang tepat. Masukan PDF resmi dapat menyusul melalui alur impor yang sudah diuji dengan fixture.

## 5. Verifikasi lintas alur

- [ ] 5.1 Rekonsiliasi operasi Fastify, Swagger, skenario keamanan dan [catatan manual per operationId](../../../docs/engineering/backend/api-testing.md). Jalankan alur akun → scan → koreksi → jurnal → Beranda/Riwayat → Asisten, termasuk jaringan putus, foto kedaluwarsa, penyimpanan ganda, dan pemulihan. Catat hasil aksesibilitas tindakan dan pesan galat.
- [ ] 5.2 Jalankan dari root `pnpm api:typecheck`, `pnpm api:build`, dan `pnpm api:test` dengan skrip yang menjalankan suite baru. Jalankan `flutter analyze`, `flutter test`, dan smoke test Android pada bagian yang terpengaruh. Verifikasi migrasi, penghapusan otomatis, dan kontrol lintas akun. Catat perintah serta hasil yang benar-benar dijalankan.
- [ ] 5.3 Jalankan build yang sama di staging dengan PostgreSQL dan bucket R2 terpisah. Uji pemilih Google pada APK release, OTP Resend dari domain terverifikasi, R2, Swagger terlindungi, job cleanup independen, restore dan rollback sebelum memakai data nyata. Verifikasi route dan TLS untuk target `api.rafitesting.cloud` pada tahap cutover yang disetujui. Catat [bukti gerbang rilis](../../../docs/engineering/backend/quality.md#gerbang-rilis-yang-harus-punya-bukti).
