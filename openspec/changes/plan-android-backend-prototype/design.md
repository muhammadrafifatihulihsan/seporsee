# Design

## Context

[Proposal](proposal.md) mendefinisikan cakupan prototipe Android. Pada baseline `616937b`, API TypeScript memiliki `GET /` dan `GET /health`, sedangkan Flutter menampilkan status lokal. [PRD v1.1](../../../docs/product/seporsee-prd-v1.1.md) memberi konteks domain. [Master desain SVG dan preview PNG](../../../assets/ui-design/README.md) memberi konteks layar. Untuk prototipe ini, spesifikasi perubahan berlaku pada keputusan yang berbeda dari capaian bertahap di PRD.

| Arah dari PRD yang perlu dibaca bersama spesifikasi | Keputusan prototipe |
| --- | --- |
| Riwayat scan aktif dan jurnal terpisah | Satu Riwayat Jurnal. Aktivitas baru terlihat setelah tindakan simpan pengguna. Hasil sementara bisa dibuka di alur aktif. |
| Kebijakan penyimpanan foto masih terbuka | Retensi media jurnal server 10 hari sejak tindakan simpan. Data entri server dan salinan privat lokal tetap tersedia sesuai kendali pengguna. |
| Voice Mode mencakup percakapan dan pembacaan jawaban | Mikrofon sekarang mendikte deskripsi scan. TTS dan Voice Mode lengkap menjadi opsi fase lanjutan. |
| OCR, jurnal, dan ringkasan ditempatkan pada fase lanjutan | Ketiganya masuk prototipe karena sudah muncul di desain. Akses akun mengikuti desain email/OTP dan Google sebelum alur inti. |
| PRD memiliki portal pembelajaran, CMS, dan katalog barcode | Ketiganya direncanakan terpisah. Impor sumber internal dapat dikerjakan tanpa antarmuka pengelola. |

## Goals / Non-Goals

- Backend memiliki kontrak yang dapat diuji untuk seluruh komponen desain yang membutuhkan data. Klien memakai kontrak yang sama untuk kamera, galeri, label, dan kamera Asisten.
- Data terkonfirmasi, asal angka, kebijakan media, dan personalisasi dapat diverifikasi secara independen dari hasil model.
- Pilihan penyedia dan ukuran beban diukur dengan fixture. Saat prototipe, satu layanan TypeScript cukup untuk API dan pekerjaan terjadwal. Pengelolaan web dan pelatihan ulang bobot model adalah cakupan fase lanjutan.

## Decisions

### 1. Batas layanan dan data

Pertahankan workspace pnpm dan entry point API. Gunakan Fastify pada Node.js dengan TypeScript dan PostgreSQL untuk kepemilikan, versi hasil serta transaksi simpan/hapus. Development memakai PostgreSQL dan SeaweedFS lokal dengan volume `api/.local/uploads/`. Production memakai PostgreSQL managed, dengan Supabase sebagai pilihan awal, serta bucket Cloudflare R2 privat. Target API adalah `api.rafitesting.cloud`. Proses terjadwal menghapus objek yang mencapai tenggat. Di Flutter, simpan data entri lokal dalam penyimpanan terstruktur per akun dan foto dalam direktori privat persisten. Mulai dengan satu layanan dan tugas cleanup yang dapat dijalankan secara independen. Ikuti [struktur modul dan kontrak](../../../docs/engineering/backend/architecture.md), [struktur object key](../../../docs/engineering/backend/storage.md), dan [runbook deployment](../../../docs/engineering/backend/deployment.md).

| Data | Informasi minimum dan pemilik |
| --- | --- |
| Identitas dan preferensi | ID akun, identitas penyedia, status verifikasi, versi dokumen yang diterima, onboarding, fokus, status alergi, gaya penjelasan, dan sakelar Beranda. |
| Draft dan versi analisis | Pemilik, jenis scan, status, kandidat serta asalnya, koreksi pengguna, basis gizi, dan versi katalog/perhitungan. Draft server berumur pendek. |
| Entri jurnal | ID simpan, pemilik, waktu konsumsi, jenis makan, porsi konsumsi, versi hasil, dan salinan angka yang dipakai. Versi sumber lama tetap bisa dirujuk. |
| Foto | ID media privat, pemilik, kaitan ke draft atau entri, status, dan tenggat `expiresAt`. Foto asli yang dipilih dan turunannya terikat siklus hidup yang sama bila ada di server. |
| Pengetahuan dan evaluasi | Catatan katalog, versi sumber, halaman/segmen dokumen, kandidat model, koreksi, dan status tinjauan. Riwayat percakapan, jurnal pribadi, dan koleksi evaluasi memiliki kontrol akses masing-masing. |

### 2. Akses dan preferensi

Google Credential Manager membuka pemilih akun Android dan memberi aplikasi Google ID token untuk diverifikasi Fastify. Server memeriksa tanda tangan, penerbit, audiens, masa berlaku, dan identitas penyedia sebelum menerbitkan sesi seporsee. Untuk jalur email, Fastify membuat OTP enam digit dan mengirimkannya ke alamat pendaftaran melalui adapter email. Gunakan Mailpit di lokal dan Resend melalui HTTPS di staging serta production. Akun email menggunakan Argon2id, OTP dan pemulihan sekali pakai, serta batas kirim dan percobaan. Hindari kebocoran keberadaan akun dari respons pemulihan. Cabut sesi saat pengguna keluar atau menghapus akun. Versi dokumen legal dapat dilihat sebelum akun dibuat. Gunakan status penyelesaian onboarding dari server untuk akun yang sudah login. [Panduan autentikasi selengkapnya](../../../docs/engineering/backend/auth.md)

Simpan fokus sebagai pilihan jamak. Untuk kartu Profil yang hanya menampilkan satu ringkasan, gunakan fokus utama yang ditetapkan pengguna atau tampilkan ringkasan jumlah fokus. Alergi terstruktur dan bahan yang ditulis sendiri dipertahankan. Pilihan Tidak ada bersifat eksklusif. Gaya penjelasan berlaku untuk format jawaban. Sakelar Beranda hanya mengubah visibilitas ringkasan. Avatar contoh di layar 17 dapat menjadi aset lokal; versi prototipe menyediakan edit nama panggilan, alergi, dan preferensi. Perubahan email, jika diekspos, membutuhkan verifikasi ulang.

### 3. Alur input, prediksi, dan kalkulasi

```text
Kamera / Galeri / Kamera Asisten
  -> pemeriksaan lokal setelah jepret atau pilih foto
     -> hidangan lolos gerbang -> Detail + kompresi -> DeepSeek vision
         -> kandidat -> konfirmasi/koreksi -> pencocokan katalog -> estimasi
     -> bukti tabel gizi -> OCR lokal -> periksa/koreksi -> hitung nilai label
     -> foto tidak jelas / belum terdeteksi -> petunjuk foto ulang
  -> hasil -> Tanya AI dan/atau Tambahkan ke Jurnal
```

- **Hidangan.** ML Kit Object Detection dengan klasifikasi memberi sinyal kategori `FOOD` sebagai gerbang, termasuk kelas dan tingkat keyakinan bila tersedia. Bounding box dan status kamera memberi petunjuk lokal. Jangan mengirim frame kamera. Saat pengguna menekan **Analisis dengan AI** setelah meninjau porsi/cara olah/deskripsi, kirim foto terkompresi ke backend. Backend meneruskan foto yang sah ke DeepSeek Flash untuk menghasilkan kandidat identitas/komponen. Periksa prediksi melalui konfirmasi di alur layar 13–14. Foto tidak mewakili berat, jumlah minyak, atau bahan tersembunyi secara pasti. Pengguna bisa mengganti nama, menambah/membuang komponen dan mengubah cara olah. Pencarian manual tersedia untuk foto yang sudah lolos tetapi hasil identifikasinya meragukan.
- **Label.** Untuk auto-detect, prioritaskan bukti tabel atau konteks kemasan yang sedang diperiksa sebelum mempertimbangkan jalur hidangan. Petunjuk label yang belum terbaca jangan dialihkan diam-diam menjadi hidangan. Di pintasan Label Gizi, fokus pemeriksaan pada tabel. Jalankan OCR Latin pada gambar tajam atau crop, normalisasi spasi dan koma desimal, lalu cocokkan kombinasi penanda struktur seperti `Informasi Nilai Gizi`, `Takaran Saji`, `Jumlah per Sajian` dan baris seperti `Energi`, `Protein`, `Lemak`, `Gula`, `Serat`, `Natrium` beserta angka dan satuan yang sesuai. Dukung bahan uji dengan satuan `g`, `mg`, `ml`, `kkal` serta basis berbeda. Kata tunggal pada iklan, barcode, merek, dan tulisan acak tidak cukup. Jika bagian penting masih tak terbaca setelah rotasi/crop/penyesuaian kontras, minta foto ulang. Setelah tabel layak terbaca, izinkan edit setiap kolom atau edit semua. Perlakukan natrium dan garam sebagai field berbeda. Ringkasan kemasan hanya muncul jika hitungannya didukung.
- **Nilai gizi.** Cocokkan alias, kondisi mentah/matang, metode olah, bagian yang dapat dimakan, dan basis data. Untuk basis per 100 g bagian yang dimakan, kalikan nilai sumber dengan berat yang telah dinormalisasi dibagi 100. Jumlahkan komponen yang tersedia dan tandai hasil parsial. Dahulukan TKPI yang cocok, label produk untuk entri paket terkait, dan sumber pelengkap atau resep yang cocok jika dibutuhkan. Minyak atau bumbu hanya dihitung bila ada data atau asumsi resep yang dapat dijelaskan. Simpan versi sumber dan metode. Hasil boleh memuat estimasi/rentang. Label seperti **Cukup** dan **Moderat** hanya dipakai jika ada ambang yang ditinjau dan konteksnya dinyatakan; tampilkan angka dan catatan keterbatasan selama dasar itu belum tersedia.
- **Kualitas dan keamanan gambar.** OCR dilakukan sebelum kompresi agresif. Resize sesuai jalur foto hidangan atau foto jurnal. Server tetap memvalidasi tipe aktual, ukuran berkas, dimensi, input skema, dan kepemilikan. Buang EXIF lokasi pada versi unggah. Foto label dapat diunggah saat simpan jurnal; perhitungan label dapat memakai teks terstruktur. Tempelkan analisis ke revisi input agar hasil lambat tidak menimpa koreksi terbaru.

### 4. Siklus simpan, sinkronisasi, dan hapus

Gunakan ID operasi simpan yang dibuat perangkat sekali per ketukan yang dikonfirmasi. Cap awal 10 hari berasal dari waktu tindakan simpan. Server menormalisasi cap perangkat yang masuk akal dan menggunakan cap waktu penerimaan pertama untuk menahan klaim waktu di masa depan. Untuk antrean offline yang sudah lewat tenggat ketika tersambung, terima data entri dan lewati unggah foto server. Retry, edit entri, akses ulang, dan pengunduhan ke perangkat kedua tidak menggeser tenggat. Simpan data jurnal serta foto lokal lebih dahulu agar kegagalan upload dapat dipulihkan. Tampilkan status menunggu sinkronisasi jika perlu.

Saat foto mencapai `expiresAt`, endpoint media langsung memperlakukan media sebagai kedaluwarsa. URL privat berdurasi pendek tidak boleh melampaui tenggat. Pekerjaan penghapusan menghapus foto, thumbnail, dan turunan di storage server dengan retry yang aman dan pengukuran keterlambatan. Akses ke entri, ringkasan, dan versi hasil tetap tersedia. Urutan sumber gambar adalah **file lokal akun → foto server aktif → aset pengganti**. Penghapusan eksplisit oleh pengguna tersinkron sebagai perubahan yang juga berlaku pada file lokal. Kedaluwarsa otomatis hanya memperbarui ketersediaan foto server.

Sediakan satu timeline untuk entri jurnal dengan tanggal, jenis makan, porsi, dan tombol **Lihat hasil analisis** serta **Tanya AI**. Gabungkan data lokal dan server berdasarkan ID entri. Gunakan revisi server atau cursor sinkronisasi serta catatan penghapusan agar perangkat yang sempat offline tidak menghidupkan kembali data. Waktu disimpan sebagai instant; kelompok tanggal Beranda memakai `Asia/Jakarta`. Ringkasan tujuh hari berisi tanggal, energi, jumlah entri, dan status kelengkapan. Foto, media di cache klien, dan hasil harus tetap terisolasi antar akun. Pemulihan setelah uninstall bergantung pada server; foto yang telah mencapai tenggat akan memakai aset pengganti jika salinan lokal hilang.

### 5. Asisten, preferensi dan sumber

Backend mengidentifikasi maksud permintaan, mengotorisasi referensi hasil/jurnal, lalu mengambil konteks minimum. Konsultasi dapat memakai preferensi eksplisit, ringkasan jurnal yang relevan dan pesan aktif. Pembatasan alergen dipakai untuk memilih kandidat yang bisa ditawarkan. Rasa manis di katalog dan kandungan gula dari label adalah fakta berbeda. Awali pendeteksian pola dari catatan terkonfirmasi dengan jendela waktu terukur dan pemeriksaan kecukupan data. Klaim tren relatif memerlukan dua periode yang dapat diperbandingkan. Informasi sesi seperti **hari ini ingin yang manis** berlaku saat itu; tawarkan konfirmasi singkat sebelum menyimpannya sebagai preferensi lintas sesi. Koreksi profil dan penghapusan jurnal berlaku pada pengambilan konteks berikutnya.

Mulai dari DeepSeek Flash untuk vision dan chat serta tool internal baca seperti pencarian katalog, kalkulasi/perbandingan, ringkasan jurnal, dan retrieval rujukan. Siapkan kontrak keluaran untuk paragraf, kartu perbandingan, peringatan, dan sitasi. Prospek penggunaan Responses API diverifikasi dari endpoint resmi. Backend membatasi putaran tool, memeriksa properti keluaran dan kepemilikan, serta membangun angka dan kutipan dari data yang benar-benar tersedia. **Tanya AI** dari Riwayat memakai data versi hasil. Foto yang kedaluwarsa tetap dapat dirujuk lewat hasil terstruktur tanpa mengirim foto lokal. Coba Pro untuk benchmark pertanyaan teks yang sulit. Pertimbangkan Tool Search jika katalog tool yang benar-benar digunakan tumbuh. Dikte boleh dimulai di perangkat; uji DeepSeek ASR untuk Bahasa Indonesia apabila kualitas perangkat perlu ditingkatkan. Simpan teks yang pengguna setujui dan tangani audio sebagai bahan pemrosesan sementara.

### 6. Jalur PDF, versi katalog, dan evaluasi

Gunakan tempat masuk privat untuk PDF tim dan proses impor internal. Catat asal, lisensi atau izin penggunaan, hash, bahasa, penerbit, halaman, edisi, status dan waktu tinjauan. Pisahkan ekstraksi halaman, status siap tinjau, dan publikasi. PDF pedoman menghasilkan segmen RAG dengan metadata halaman; tabel komposisi melalui normalisasi, validasi baris/satuan/basis, dan publikasi sebagai versi katalog. Jangan memasukkan dokumen belum diperiksa atau aturan yang sudah dicabut sebagai rujukan terkini. Mulai retrieval dari pencarian teks dan filter metadata. Nilai kebutuhan pencarian semantik dari hasil uji kutipan dan cakupan.

Ukur kandidat sebelum koreksi dan hasil setelah koreksi menurut versi model, parser, prompt, atau katalog. Simpan ukuran koreksi per field yang dibutuhkan untuk perbaikan. Seleksi contoh yang boleh dipakai lintas pengguna berdasarkan tujuan penggunaan, izin yang berlaku, relevansi, minimisasi data, dan tinjauan manusia. Pisahkan contoh penyetelan dari set evaluasi tetap. Gunakan PDF tim, fixture, dan hak pakai yang jelas untuk pembuktian. Kebiasaan pribadi di jurnal tersedia untuk konteks pemiliknya. Persetujuan jurnal dan dasar pemrosesan data pengembangan perlu ditetapkan sesuai tujuan masing-masing sebelum pilot berdata pengguna. Kunci API tetap di lingkungan server; foto, rekaman, percakapan, dan kredensial asli tidak masuk repositori.

### 7. Peta layar dan kontrak HTTP

| Layar | Data, aksi, atau tanggung jawab klien |
| --- | --- |
| [00 Sistem desain](../../../assets/ui-design/svg/00-design-system-and-components.svg) | Form dan OTP memakai validasi server. Dialog Hapus punya konfirmasi. Urungkan punya operasi pemulihan. Navbar dan visual gizi dirender lokal. |
| [01 Splash](../../../assets/ui-design/svg/01-splash-screen.svg) | Pulihkan sesi dan status onboarding; tangani kegagalan jaringan. |
| [02 Getting Started](../../../assets/ui-design/svg/02-getting-started.svg) | Aset, tombol Mulai Sekarang, dan perpindahan ke autentikasi berjalan lokal. |
| [03 Daftar](../../../assets/ui-design/svg/03-daftar-akun.svg) | Nama, email, sandi, persetujuan berversi, dan daftar Google. Kontrol lihat sandi lokal. |
| [04 OTP](../../../assets/ui-design/svg/04-verifikasi-otp-email.svg) | Alamat tujuan, ubah alamat, verifikasi enam digit, kirim ulang, jeda, dan alternatif Google. |
| [05 Masuk](../../../assets/ui-design/svg/05-login-masuk.svg) | Login, pemulihan sandi, Google, sesi, dan tautan dokumen. |
| [06 Ketentuan & Privasi](../../../assets/ui-design/svg/06-syarat-ketentuan-dan-privasi.svg) | Dua dokumen berversi, tanggal efektif, dan informasi penggunaan, retensi serta penghapusan. |
| [07 Fokus](../../../assets/ui-design/svg/07-onboarding-1-fokus.svg) | Pilihan fokus jamak, simpan progres, lewati. |
| [08 Alergi](../../../assets/ui-design/svg/08-onboarding-2-alergi.svg) | Chip standar, tambah/hapus bahan, Tidak ada, lewati, catatan keterbatasan foto. |
| [09 Gaya & Jurnal](../../../assets/ui-design/svg/09-onboarding-3-gaya-belajar.svg) | Gaya penjelasan, sakelar ringkasan, selesai atau lewati. |
| [10 Beranda](../../../assets/ui-design/svg/10-beranda.svg) | Ringkasan hari ini, makro, sumber, tujuh titik tren, entri terbaru, serta pintasan kamera, galeri, Asisten dan label. |
| [11 Asisten](../../../assets/ui-design/svg/11-asisten.svg) | Konsultasi atau bandingkan, kamera, kirim, tabel, sumber, alergi, salin lokal, lanjut tanya. |
| [12 Kamera](../../../assets/ui-design/svg/12-scan-kamera.svg) | Preview, flash, bounding box, status deteksi, jepret, galeri dan pemilihan jalur lokal. |
| [13 Detail](../../../assets/ui-design/svg/13-scan-konfirmasi-porsi.svg) | Foto ulang, kecil/sedang/besar/gram, cara olah, deskripsi dan dikte. Gunakan alur detail/hasil untuk mengonfirmasi kandidat. |
| [14 Estimasi](../../../assets/ui-design/svg/14-scan-hasil-estimasi.svg) | Edit porsi, energi dan rentang bila tersedia, makro, serat/natrium, metode/sumber, Tanya AI, Tambahkan ke Jurnal. |
| [15 Label](../../../assets/ui-design/svg/15-scan-label-gizi.svg) | Nama/berat bersih jika diketahui, ukuran sajian, koreksi semua/per baris, ringkasan kemasan, konfirmasi, Tanya AI dan simpan. |
| [16 Riwayat](../../../assets/ui-design/svg/16-riwayat.svg) | Timeline per tanggal, jenis/waktu makan, porsi, pembesaran foto, lihat hasil, Tanya AI, penghapusan lewat aksi yang sesuai. |
| [17 Profil](../../../assets/ui-design/svg/17-profil.svg) | Identitas, avatar contoh, edit, alergi, preferensi, ketentuan, kelola data/foto, keluar, hapus akun. |

Nama rute ini merupakan rancangan integrasi. Setiap irisan menulis skema Fastify dan OpenAPI untuk Swagger UI, tes otomatis dan keamanan yang sesuai, serta skenario manual yang ditelusuri per `operationId`. `GET /health` tetap kompatibel. Gunakan satu skema kesalahan yang dapat ditangani klien dengan kode stabil, pesan Indonesia, status yang bisa dipulihkan, dan ID permintaan. [Panduan Swagger dan seluruh pengujian operasi](../../../docs/engineering/backend/api-testing.md)

| Domain | Rute kandidat dan kontrak penting |
| --- | --- |
| Akses | `GET /v1/legal/current`, `POST /v1/auth/register`, `POST /v1/auth/email/verify`, `POST /v1/auth/google`, dan operasi sesi, kirim ulang, ubah alamat, dan pemulihan. |
| Profil | `GET /v1/me`, `PATCH /v1/me/profile`, `PATCH /v1/me/preferences` dengan progres onboarding, versi persetujuan via alur legal, serta permintaan penghapusan terkonfirmasi. |
| Analisis | `POST /v1/scans`, `GET /v1/scans/{id}`, `POST /v1/scans/{id}/confirmations`. Respons membedakan menunggu analisis, perlu koreksi, terkonfirmasi, tidak tersedia, dan kegagalan yang dapat dicoba ulang. |
| Jurnal dan media | `POST /v1/journal-entries`, `GET /v1/journal-entries`, `GET /v1/journal-entries/{id}` dan operasi edit, hapus, pulihkan, foto privat. Kirim ID simpan, waktu konsumsi, versi hasil, status foto, revisi, dan cursor sinkronisasi. |
| Beranda | `GET /v1/home` mengembalikan ringkasan dan tren dari entri server serta entri terbaru. Saat ada perubahan lokal tertunda, klien dapat menghitung ulang sementara dari catatan lokal yang ditandai belum sinkron. |
| Asisten | `POST /v1/conversations`, `POST /v1/conversations/{id}/messages`. Input membawa mode dan referensi versi scan/jurnal yang diizinkan. Keluaran memuat blok teks/tabel/peringatan/sumber. |

## Risks / Trade-offs

- **Filter Food umum bisa keliru.** Uji foto hidangan lokal, bahan mentah, kemasan depan, objek biasa, serta kondisi model belum siap. Hitung false accept dan false reject. Ambang deteksi dan batas ukuran unggahan mengikuti hasil uji perangkat.
- **Foto kedaluwarsa masih bisa berada pada salinan turunan.** Batasi durasi URL, hilangkan cache publik, periksa kebijakan object versioning dan cadangan, serta ukur selisih tenggat akses dan penghapusan objek. Konfirmasi kebijakan pemrosesan dan retensi penyedia secara terpisah sebelum pilot berdata nyata.
- **Pola jurnal bisa bias karena pencatatan parsial.** Pakai bukti dari entri terkonfirmasi dan uji konflik preferensi. Gunakan kata “catatan” saat menyebut pola. Jangan menafsirkan entri yang hilang sebagai konsumsi nol.
- **Klaim gizi atau sitasi dapat salah meskipun skema valid.** Cocokkan angka dan referensi terhadap data retrieval sebelum menampilkan. Perlakukan teks OCR/PDF, lampiran, dan keluaran model sebagai data tak tepercaya.
- **Efisiensi sulit dinilai dari harga per panggilan.** Ukur sukses per skenario, koreksi kandidat/OCR, latensi p50/p95, ukuran unggahan, jumlah panggilan dan retry, token/cache hit, serta cakupan sumber. Gunakan fixture sintetis. Ambang dan baseline dicatat saat uji, bukan diklaim dari angka mockup.

## Migration Plan

Fondasi saat ini belum mempunyai data produk. Tambahkan migrasi per irisan dan kelompokkan integrasi provider di lingkungan uji. Publikasikan katalog dan dokumen versi baru setelah tinjauan, dengan kemungkinan kembali ke versi aktif sebelumnya. Jika integrasi vision atau chat gagal, hentikan fitur yang bergantung padanya sambil menjaga akses ke entri yang sudah tersimpan. Retensi yang sudah berjalan harus tetap berlaku saat fitur dihentikan. Penghapusan data mengikuti transaksi atau pekerjaan retry terpisah hingga selesai.

## Rujukan teknis dan fixture

- [Google ML Kit Object Detection](https://developers.google.com/ml-kit/vision/object-detection) · [Text Recognition Android](https://developers.google.com/ml-kit/vision/text-recognition/v2/android) · [Penyimpanan aplikasi Android](https://developer.android.com/training/data-storage/app-specific) · [Verifikasi Google ID token](https://developers.google.com/identity/gsi/web/guides/verify-google-id-token)
- [DeepSeek Vision](https://api-docs.deepseek.com/guides/vision/) · [Responses API](https://api-docs.deepseek.com/api/create-response/) · [Daftar model](https://api-docs.deepseek.com/api/list-models/) · [Tool Calls dan Tool Search](https://api-docs.deepseek.com/guides/tool_calls/) · [Context Caching](https://api-docs.deepseek.com/guides/kv_cache/) · [ASR](https://api-docs.deepseek.com/guides/asr/) · [TTS](https://api-docs.deepseek.com/guides/tts/)
- [TKPI 2020 Kemenkes](https://repository.kemkes.go.id/book/668) · [USDA FoodData Central](https://fdc.nal.usda.gov/data-documentation/) · [PerBPOM tentang Informasi Nilai Gizi](https://jdih.pom.go.id/view/slide/1758/10/2026/07a9e29fbc790b3dd342731eb800cde4) · [UU Pelindungan Data Pribadi](https://peraturan.bpk.go.id/Details/229798/uu-no-27-tahun-2022?id=fnb) · [Ketentuan DeepSeek Open Platform](https://cdn.deepseek.com/policies/en-US/deepseek-open-platform-terms-of-service.html)
- [Fixture sintetis proyek](../../../assets/illustrations/README.md). Foto biskuit memuat **20 g, 110 kkal, sekitar delapan sajian, dan garam**. Mockup layar 15 memuat **30 g, 140 kkal, empat sajian, dan natrium**. Gunakan foto sebagai fixture OCR dan nilai mockup sebagai fixture UI/kalkulasi terpisah. Besaran gizi contoh pada layar lain juga perlu hasil acuan independen.
