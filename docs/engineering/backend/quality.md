# Verifikasi backend dan kesiapan rilis

Panduan ini melengkapi [quality gates proyek](../quality-gates.md) dan [baseline keamanan](../security-baseline.md). Setiap irisan harus punya bukti untuk batas yang diubah. Lulus dokumen atau mock membuktikan tingkat pengujian tersebut. Kesiapan produksi memerlukan build aplikasi, tes integrasi, dan operasi pada target yang benar-benar dipakai.

## Lapisan pengujian

| Lapisan | Lingkungan dan bukti yang diharapkan |
| --- | --- |
| Unit | Pakai `node:test` yang sudah ada untuk kalkulasi gizi, klasifikasi OCR terstruktur, jam retensi, dan state OTP dengan clock terkendali. Uji data tak lengkap, satuan, nilainya nol, dan batas waktu sebelum/sesudah tenggat. |
| HTTP/kontrak | `fastify.inject()` untuk schema request/response, autentikasi, kepemilikan, status galat dan idempotensi. Cocokkan setiap operasi dengan OpenAPI, Swagger dan konsumsi Flutter. Pastikan pesan publik berbahasa Indonesia dan field sensitif tidak terserialisasi. |
| Integrasi | PostgreSQL dan S3 lokal sungguhan, Mailpit untuk email. Jalankan migrasi, transaksi paralel, penghapusan media, refresh sesi, retry konflik, dan pemulihan kegagalan parsial. Ulangi tes adapter pada bucket/proyek staging khusus. |
| Android end-to-end | Akun baru → OTP atau Google → scan → koreksi → Tambahkan ke Jurnal → Riwayat/Beranda → Tanya AI. Uji perangkat tanpa akun Google, pengguna membatalkan, jaringan terputus, foto kedaluwarsa, pindah perangkat, dan logout antar akun. |
| Manual per operasi dan UAT | Uji setiap method/path atau operasi internal dengan fixture, ikuti status dan efek yang didokumentasikan, catat hasil dan build. Untuk fitur yang terlihat pengguna, uji lewat layar Android normal. Gunakan [matriks uji API](api-testing.md). |
| Provider dan AI | Default CI memakai respons terkontrol dan fixture. Smoke test nyata di staging mengukur OTP Resend ke inbox, token Google build rilis, put/get/head/delete R2, serta model DeepSeek yang tersedia. Catat biaya/token, p50/p95, kualitas dan jumlah retry per **hasil berhasil**. |

Perintah dasar dari root adalah `pnpm install --frozen-lockfile`, `pnpm api:typecheck`, `pnpm api:build`, dan `pnpm api:test`. Pada baseline, skrip `api:test` masih menunjuk satu file health test. Perbarui saat suite baru dibuat dan pastikan tes baru benar-benar dijalankan. Tambahkan skrip lint, migrasi, integrasi, dan menjalankan cleanup saat implementasinya ada. Untuk Flutter gunakan `flutter analyze --fatal-infos`, `flutter test`, serta uji perangkat Android yang relevan. [Pengujian Fastify](https://fastify.dev/docs/latest/Guides/Testing/)

## Pemeriksaan security dan clean code

- Otorisasi pemilik dilakukan di setiap akses objek, termasuk media, entri lama, tool Asisten, dan endpoint admin. Uji akses tamu dan dua akun dengan ID objek yang valid. Gunakan role database dan storage terbatas. CORS atau tampilan aplikasi tidak dijadikan pelindung akses.
- Uji pembatasan percobaan OTP dan resend, token yang sudah dipakai atau kedaluwarsa, login Google salah audiens, kepemilikan sebelum penautan, rotasi refresh, dan pencabutan sesi. Uji kegagalan email dan transaksi paralel. Jangan menguji dengan akun nyata di CI.
- Verifikasi file valid, tipe yang salah, gambar rusak, ukuran terlalu besar, metadata sensitif, filename yang tidak aman, serta penghapusan media sementara setelah kegagalan. Worker hanya memproses objek yang dibuat atau dirujuk oleh alur sah dan mematuhi tenggat.
- Tolak perubahan domain berdasarkan output model yang tak tervalidasi. Uji isi OCR/PDF yang meminta akses data lain untuk memastikan kontrol otorisasi dan mutasi di backend tetap bekerja. Jangan memasukkan kredensial, OTP, foto, transkrip, alergi, atau isi chat ke log operasional.
- Saat review, periksa satu tanggung jawab per modul yang diuji, reuse kalkulasi gizi dan kontrol akses, transaksi pendek, query terparameter, penamaan domain yang konsisten, serta batas yang jelas antara route, use case, persistence, dan adapter. Hindari wrapper yang hanya meneruskan parameter atau salinan tipe yang tidak mewakili batas trust.
- CI wajib menjalankan lint/typecheck, unit, kontrak, integrasi lokal, validasi OpenAPI, pemeriksaan dependensi, dan pemindaian secret. Tambahkan analisis keamanan statis sesuai jalur yang diubah dan reviewer defensif untuk auth, media, provider, atau data privat. Tinjau dependensi dan lisensinya. Perbaiki temuan yang dapat ditindaklanjuti atau catat keputusan pengecualian yang ditinjau.

[OWASP ASVS](https://cheatsheetseries.owasp.org/IndexASVS) · [OWASP REST Security](https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html) · [Panduan autentikasi](auth.md) · [Kontrol media](storage.md)

## Gerbang rilis yang harus punya bukti

- [ ] Build dari lockfile dan image/artefak yang ditelusuri ke commit. CI lulus pada kode dan migrasi yang akan dirilis.
- [ ] Swagger dan dokumen OpenAPI bisa diakses pada lingkungan yang benar, setiap operasi mempunyai hasil tes otomatis serta pemeriksaan manual, dan akses docs/API di production sesuai otorisasi.
- [ ] Verifikasi Google dengan konfigurasi rilis Android, OTP pada inbox nyata, dan pemulihan akun. Cek DNS sender, bounce, rate limit, dan alarm kuota.
- [ ] Verifikasi hostname Cloudflare dan origin melalui kesiapan API. Uji PostgreSQL, R2 privat, dan scheduler cleanup pada host terpilih. Uji foto tetap tertutup saat 10 hari lewat, objek dibersihkan tanpa login pengguna, serta entri tetap terbuka dari perangkat lain.
- [ ] Uji restart dan restore PostgreSQL/object storage pada lingkungan terisolasi. Verifikasi rollback aplikasi, migrasi kompatibel, serta pencegahan pemulihan foto kedaluwarsa. Tetapkan target kehilangan data dan waktu pemulihan berdasarkan hasil simulasi.
- [ ] Catat lokasi pengolahan data, dasar penggunaan dan evaluasi data pengguna, retensi pihak ketiga, dan jalur permintaan hapus. Tinjau dokumen ketentuan/privasi terhadap perilaku sebenarnya.
- [ ] Ukur latensi di jalur inti, ukuran unggahan, pool DB, cold start, konsumsi DeepSeek, serta antrean penghapusan. Tetapkan target dan alert berdasarkan uji nyata. Dokumentasikan siapa yang menangani kegagalan dan kapan harus pindah dari paket gratis.

Paket gratis yang tidur atau dijeda masih layak untuk demo. Persetujuan production bergantung pada hasil gerbang ini, termasuk ketersediaan kerja cleanup yang independen dari trafik.
