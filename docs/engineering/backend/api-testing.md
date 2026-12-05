# Swagger dan pengujian setiap API

Dokumen ini menetapkan kontrak pengujian ketika Fastify diimplementasikan. Saat ini server penanda hanya menyediakan `GET /` dan `GET /health`. Rute, Swagger, suite integrasi, dan bukti UAT ditambahkan per irisan melalui [checklist OpenSpec](../../../openspec/changes/plan-android-backend-prototype/tasks.md).

## Dokumentasi API yang wajib tersedia

1. Pasang `@fastify/swagger` dan `@fastify/swagger-ui` yang kompatibel dengan Fastify. Daftarkan generator dalam mode dinamis **sebelum rute**. Gunakan schema Fastify yang sama untuk validasi request, serialisasi respons, dan kontrak OpenAPI. Tetapkan `operationId` unik dan stabil per method/path, skema auth, status galat yang relevan, dan contoh sintetis.
2. Gunakan `/docs` untuk Swagger UI dan `/docs/json` untuk dokumen OpenAPI pada lokal atau staging. Di staging, batasi akses sesuai kebutuhan tim dan arahkan **Try it out** ke lingkungan uji. Production menyajikan dokumentasi hanya kepada operator terotorisasi jika diaktifkan. Proteksi UI, JSON, dan seluruh aset Swagger. Simpan contoh token yang jelas berupa placeholder, serta hindari persist token di browser pada dokumentasi bersama.
3. CI menghasilkan dan memvalidasi OpenAPI. Cocokkan operasi bisnis yang terdaftar dengan kontrak dan cakupan tes berdasarkan `operationId`. Rute operasional yang sengaja tidak ditampilkan di Swagger umum tetap mempunyai inventaris internal dan tes akses. Periksa perubahan kontrak yang memutus klien sebelum digabung.

[Generator OpenAPI Fastify](https://github.com/fastify/fastify-swagger) · [Swagger UI Fastify](https://github.com/fastify/fastify-swagger-ui) · [Pengujian Fastify](https://fastify.dev/docs/latest/Guides/Testing/)

## Definisi selesai per operasi

| Bukti | Minimum yang berlaku |
| --- | --- |
| Kontrak | Method/path atau nama operasi internal, tujuan, parameter, body, status sukses/galat, auth, skema respons dan contoh. |
| Otomatis | Minimal satu uji sukses untuk tiap operasi dan seluruh kondisi gagal atau batas yang bermakna. Uji skema respons dan perubahan data yang benar. Operasi mutasi juga menguji retry/duplikasi, transaksi, atau kegagalan parsial jika relevan. |
| Keamanan | Uji token hilang/salah, izin dan kepemilikan lintas akun, limit, sanitasi log, serta input tidak tepercaya sesuai risiko rute. Gunakan dua akun sintetis untuk isolasi. Periksa pekerjaan provider dan scheduler dengan akses yang sama sempitnya. |
| Manual | Satu catatan per operasi yang memuat `operationId`, lingkungan dan versi build, prasyarat, langkah dari Swagger/klien HTTP atau layar Android, input uji, ekspektasi status dan efek yang dilihat pengguna, hasil/evidence, serta pembersihan fixture. |

Jalankan uji rute menggunakan `node:test` dan `fastify.inject()`. Pakai PostgreSQL, SeaweedFS, dan Mailpit nyata dalam integrasi lokal. Hasil test mock dilaporkan sebagai test mock. Verifikasi adapter Resend, R2, Google, dan Deploy di staging dengan akun serta fixture tim. UAT yang melibatkan mutasi memakai staging. Di production, smoke test memakai operasi yang aman sesuai runbook rilis yang disetujui.

## Skenario manual minimum untuk cakupan prototipe

Tabel ini adalah acuan untuk memecah semua method/path aktual ke catatan per operasi. Isi nama rute, status HTTP spesifik, dan bukti eksekusi ketika irisan diimplementasikan. Skenario di bawah masih berstatus rencana.

| Kelompok operasi | Jalur pengguna yang diharapkan | Jalur gagal/pemulihan yang perlu dilihat |
| --- | --- | --- |
| Root, health, readiness, dan Swagger | Cocokkan status server dan dependensi inti. Buka UI dan JSON OpenAPI serta coba satu panggilan dengan fixture. | Matikan satu dependensi pada lingkungan uji dan periksa status readiness. Buka dokumentasi yang dibatasi tanpa akses operator. |
| Dokumen legal, daftar, OTP, ubah alamat, dan kirim ulang | Lihat versi legal, daftar, ambil OTP dari Mailpit atau inbox Resend, lalu verifikasi. | Gunakan kode salah, kedaluwarsa, sudah dipakai, pengiriman gagal, ganti alamat dan kode lama, atau jeda kirim ulang. |
| Google, login password, reset, refresh, dan logout | Uji pemilih akun di APK yang benar, token baru, pemulihan, perpanjangan sesi, lalu logout. | Batalkan pemilih, tolak audiens yang salah, uji benturan akun, respons pemulihan netral, dan akses setelah sesi dicabut. |
| Profil, onboarding, alergi, preferensi | Perbarui identitas dan preferensi, lanjutkan onboarding setelah jeda, dan nonaktifkan ringkasan. | Uji input tidak sah, lewati preferensi opsional, coba akses akun lain. |
| Scan hidangan dan konfirmasi | Pilih atau jepret foto valid, panggil analisis, periksa kandidat, koreksi porsi, lalu lihat estimasi. | Foto yang gagal gerbang jangan sampai diunggah. Tampilkan pemulihan foto ulang, timeout, retry, serta kegagalan menemukan sumber. |
| OCR label | Baca label, konfirmasi satuan dan porsi, lalu hitung per sajian dan kemasan bila datanya cukup. | Label kabur, angka dan satuan tidak sah, dan jumlah sajian tidak diketahui. |
| Tambah, baca, edit, hapus, dan pulihkan jurnal | Simpan satu entri secara eksplisit, buka detail, ubah konsumsi, keluarkan, pulihkan atau hapus. | Ulangi request simpan, putuskan jaringan, uji isolation akun kedua, dan verifikasi perubahan Beranda. |
| Media dan cleanup | Buka foto privat, uji foto pada tenggat 10 hari menggunakan jam uji, lihat foto lokal atau aset pengganti, dan periksa objek R2 sudah diproses. | Akses foto akun lain, uji file yang tidak sesuai atau terlalu besar, hapus eksplisit, dan ulangi cleanup yang sempat gagal. |
| Beranda | Periksa ringkasan harian, tren tujuh hari, entri terbaru, serta pengaturan tampil/sembunyi. | Uji kosong vs nol, Zona Asia/Jakarta saat ganti tanggal, dan retry sinkronisasi. |
| Asisten dan sumber | Ajukan pertanyaan konsultasi, perbandingan, dan lanjutan dari entri; verifikasi sitasi serta respons ketika foto server sudah tiada. | Uji data tipis, respons provider gagal, prompt yang meminta data akun lain, dan klaim yang tidak punya sumber. |
| Impor PDF dan hapus akun | Impor fixture, tinjau, terbitkan, dan verifikasi halaman sumber. Tinjau dampak hapus akun dan lihat status penyelesaian. | Tolak PDF bermasalah, cek larangan impor bagi non-operator, batalkan penghapusan sebelum konfirmasi, lalu uji cleanup dan sesi tercabut setelah konfirmasi. |
