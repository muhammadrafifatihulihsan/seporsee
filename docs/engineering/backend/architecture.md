# Arsitektur dan struktur backend

Keputusan stack ada di [ADR 0001](../../decisions/0001-backend-stack.md). Struktur berikut adalah target implementasi. Tambahkan file dan dependensi ketika irisan pertama membutuhkannya.

```text
api/
  src/
    app.ts                 # buildApp, register plugin dan rute
    index.ts               # env, listen, shutdown
    config/                # validasi konfigurasi saat startup
    plugins/               # koneksi DB, sesi, logging, adapter eksternal
    modules/
      auth/                # identitas, OTP, sesi
      profiles/            # preferensi, alergi, persetujuan
      food-catalog/        # katalog, porsi, kalkulasi gizi
      food-recognition/    # scan hidangan dan hasil OCR
      journal/             # konsumsi, ringkasan, sinkronisasi
      media/               # otorisasi file, status, retensi
      assistant/           # percakapan, tool baca, validasi jawaban
      knowledge/           # impor PDF, retrieval dan versi sumber
    jobs/                  # entry point cleanup dan impor yang diperlukan
  migrations/              # migrasi SQL versi aplikasi
  tests/                   # unit, HTTP, integrasi dan fixture sintetis
```

## Fastify dan batas modul

- Pisahkan factory aplikasi dari `listen()`. Gunakan plugin Fastify per domain. Gunakan JSON Schema request dan response sebagai kontrak dan sumber OpenAPI. Pertahankan `GET /` dan `GET /health` yang sudah digunakan untuk pengecekan fondasi. Tambahkan `GET /ready` untuk dependensi inti tanpa memanggil DeepSeek atau mengirim email setiap probe.
- Route menerjemahkan HTTP, menjalankan autentikasi, dan memvalidasi bentuk data. Service menangani operasi bisnis, otorisasi objek, transaksi, serta pemulihan. Query PostgreSQL dan panggilan provider berada di batas modul atau adapter. Dependensi antar modul memakai fungsi dan kontrak yang jelas, dengan istilah yang sama antara OpenAPI dan Flutter.
- **Wajib menjaga batas tanggung jawab.** Saat irisan bertambah, pisahkan route, schema, use case dan persistence/adapter di folder domain yang memilikinya. Contoh, alur OTP terbagi antara route/schema, service yang membuat dan memverifikasi tantangan, query PostgreSQL, dan adapter pengiriman. Buat file terpisah jika ia punya alasan berubah dan bisa diuji sendiri. Review file yang menggabungkan operasi independen atau perubahan berulang pada alasan berbeda. Hindari service pusat yang berisi semua domain, repository generik sebelum ada kebutuhan, dan pemecahan file mekanis berdasarkan jumlah baris.
- Lakukan validasi skema secara sinkron. Pengecekan sesi, kepemilikan dan referensi DB masuk ke hook/handler atau service, setelah skema lolos. Gunakan hanya skema dari kode tepercaya. Skema respons membatasi field yang dapat keluar. Gunakan kode galat stabil dan pesan Bahasa Indonesia. Jangan kirim stack trace atau error mentah provider.
- Batasi ukuran body termasuk stream multipart. Atur timeout, konkurensi analisis, dan backpressure berdasarkan pengujian. Gunakan log terstruktur Fastify, ID permintaan dan redaksi field sensitif. Set `trustProxy` untuk hop/proxy yang diketahui. Hentikan penerimaan request saat shutdown, beri waktu request aktif selesai, lalu tutup pool dan koneksi.

[Validasi Fastify](https://fastify.dev/docs/latest/Reference/Validation-and-Serialization/) · [Rekomendasi Fastify](https://fastify.dev/docs/latest/Guides/Recommendations/) · [Kebijakan LTS Fastify](https://fastify.dev/docs/latest/Reference/LTS/)

## Kontrak API dan Swagger

Daftarkan `@fastify/swagger` sebelum rute bisnis agar schema rute menjadi sumber OpenAPI yang dapat diekspor. Daftarkan `@fastify/swagger-ui` dengan akses sesuai lingkungan. Setiap operasi punya `operationId` stabil dan jejak ke tes otomatis serta skenario manual. Rute workflow internal didokumentasikan untuk operator dengan akses terpisah. [Cara menguji API](api-testing.md)

## PostgreSQL

- Gunakan SQL berparameter dan satu pool per proses. Mulai dengan driver PostgreSQL standar dan migrasi versi yang dapat dijalankan dari CI/host. Sesuaikan total pool dengan batas host dan jumlah replika. Gunakan role runtime, migrasi, dan backup yang dibatasi menurut tugasnya.
- Simpan instant sebagai `timestamptz` dan kelompokkan catatan di `Asia/Jakarta`. Simpan satuan bersama nilai; gunakan tipe numerik dan normalisasi yang sesuai untuk perhitungan gizi serta hindari pencampuran basis sajian. Tetapkan foreign key, unique key identitas provider dan ID operasi jurnal per akun. Tambahkan indeks untuk timeline per pemilik/waktu, cursor, dan antrian media menurut waktu kedaluwarsa.
- Ambil kepemilikan dari sesi dalam setiap query sumber daya milik pengguna. Tulis perubahan yang harus konsisten dalam transaksi pendek. Panggilan provider berada di luar transaksi. Untuk retry operasi dan pekerjaan terjadwal, gunakan ID unik dan klaim batch yang atomik. Selalu uji efek akhir pada dua request yang berbarengan.
- Pakai schema privat atau batasi akses Data API jika layanan managed otomatis mengekspos schema. Pilih koneksi migrasi dan runtime secara sadar. Hindari ekstensi penyedia sebagai syarat awal bisnis. PostgreSQL full-text search dan metadata dokumen cukup untuk baseline retrieval.

[Dokumentasi PostgreSQL](https://www.postgresql.org/docs/current/) · [Panduan pooling Supabase](https://supabase.com/docs/guides/database/connecting-to-postgres/pooling-and-limits)

## Batas integrasi

| Batas | Perilaku yang dijaga |
| --- | --- |
| Android → Fastify | ML Kit menjadi gerbang foto hidangan di Android. Foto lolos dikompresi sebelum unggah. Klien tetap diperlakukan sebagai input tak tepercaya. |
| Fastify → DeepSeek | DeepSeek Flash mengusulkan identitas hidangan. Backend memvalidasi kandidat, memproses koreksi dan menghitung angka dari katalog atau label terkonfirmasi. Tool Asisten memakai data milik akun dan bersifat baca. |
| Fastify → S3 / email / Google | Provider terhubung di composition root. Kredensial dan citra runtime di luar kode domain. S3 lokal memakai SeaweedFS, production memakai R2. Mailpit dipakai di lokal, production mengirim melalui Resend HTTPS. Tes kontrak membuktikan perilaku lokal dan staging. |
| PDF → katalog/RAG | Operator mengimpor dokumen privat. Data perlu tinjauan dan versi sumber sebelum dipakai. PDF, OCR, dan keluaran model masuk sebagai data tak tepercaya. |

[Kontrak perilaku, peta layar, dan rute kandidat](../../../openspec/changes/plan-android-backend-prototype/design.md)
