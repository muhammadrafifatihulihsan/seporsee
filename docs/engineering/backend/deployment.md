# Lingkungan, provider gratis, dan deployment

## Pilihan awal

| Lingkungan | Database | Media dan PDF | Email OTP | Ingress |
| --- | --- | --- | --- | --- |
| **Development lokal dan CI** | PostgreSQL lokal dengan database uji terisolasi | SeaweedFS S3 lokal, volume development `api/.local/uploads/` | Mailpit atau adapter tes yang sesuai | HTTP lokal; bind ke loopback jika tidak diperlukan dari perangkat lain |
| **Staging** | Proyek PostgreSQL terpisah, Supabase Free dapat dipakai jika sesuai | Bucket R2 khusus staging | Resend HTTPS dengan pengirim uji terverifikasi | Host uji atau tunnel tim dengan data sintetis |
| **Production** | PostgreSQL managed, Supabase sebagai pilihan awal setelah uji kapasitas dan restore | Cloudflare R2 privat, bucket production terpisah | Resend HTTPS dengan domain pengirim terverifikasi | `api.rafitesting.cloud` melalui Cloudflare dan origin yang lulus kesiapan |

Google Credential Manager dipakai untuk Android. Gunakan konfigurasi OAuth yang sesuai lingkungan dan sertifikat APK. Contoh domain email pengirim adalah `mail.rafitesting.cloud`. Verifikasi DNS di Resend sebelum pengiriman nyata. Alamat API dan domain pengirim mempunyai konfigurasi terpisah. [Verifikasi domain Resend](https://resend.com/docs/dashboard/domains/introduction)

### Hostname dan tunnel

Pemilik menyebut `rafitesting.cloud` sudah terhubung ke Cloudflare dan `rafi-local-server` tersedia sebagai rujukan tunnel. Resolver lokal mengembalikan record A untuk `api.rafitesting.cloud` pada 6 Desember 2026. Pemeriksaan ini hanya memastikan resolusi DNS. Kondisi Published Application, origin, TLS end-to-end, health check, dan kesiapan API masih perlu diverifikasi setelah API dijalankan.

Saat provisioning disetujui, cocokkan Published Application dengan hostname dan origin Fastify. Jika `cloudflared` dan Fastify satu host, arahkan origin ke port loopback; jika berbeda container, gunakan jaringan privat dan nama service. Batasi proxy tepercaya ke ingress yang diketahui, jangan terima identitas klien dari header proxy yang bisa dipasang sembarang, dan terapkan autentikasi Fastify pada rute bisnis. Lindungi Swagger UI dan ekspor OpenAPI di production dengan akses operator atau biarkan keduanya tersedia di staging. PostgreSQL, Mailpit, layanan manajemen SeaweedFS, serta job internal tidak dipublikasikan melalui hostname API. [Cloudflare Published Applications](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/routing-to-tunnel/) · [Panduan Swagger dan pemeriksaan manual](api-testing.md)

### Perbandingan provider

Kuota dan syarat di bawah dicek pada **6 Desember 2026** dari dokumentasi publik. Aktivasi akun tim, verifikasi identitas, konfigurasi DNS, dan percobaan pengiriman email masih perlu dibuktikan di staging.

| Opsi | Gratis dan billing | Pilihan untuk seporsee |
| --- | --- | --- |
| **Supabase PostgreSQL** | Free mencantumkan database 500 MB, jeda proyek setelah satu minggu aktivitas rendah, dan tanpa backup otomatis atau PITR. | Free hanya opsi staging/demo. Untuk production, pilih paket managed dan prosedur backup yang lolos gerbang rilis. PostgreSQL lokal dan migrasi aplikasi tetap menjadi baseline development; provider PostgreSQL lain dapat dipilih jika kontrak yang sama lulus. [Harga Supabase](https://supabase.com/pricing) · [Pause proyek](https://supabase.com/docs/guides/platform/free-project-pausing) |
| **Cloudflare R2 Standard** | Paket Standard mencantumkan kuota 10 GB-bulan storage, satu juta operasi Class A dan sepuluh juta Class B per bulan. Penggunaan di luar kuota mengikuti billing akun. | Storage production yang dipilih pemilik. Gunakan endpoint S3 R2, region `auto`, serta kredensial yang dibatasi ke bucket terkait. [R2 pricing](https://developers.cloudflare.com/r2/pricing/) · [Kompatibilitas API S3](https://developers.cloudflare.com/r2/api/s3/api/) |
| **Resend Free** | Paket $0 per bulan mencakup 3.000 email/bulan, dengan batas 100 per hari, 3 domain, 3 inbox, dukungan tiket, 10.000 automation runs, dan retensi data paket 30 hari. | Provider OTP seporsee melalui HTTPS. Domain bawaan `resend.dev` hanya untuk uji ke email akun tim; verifikasi domain atau subdomain pengirim di DNS untuk mengirim OTP ke alamat pengguna. [Harga Resend](https://resend.com/pricing) · [Batas domain resend.dev](https://resend.com/docs/knowledge-base/403-error-resend-dev-domain) |

Supabase Auth punya batas bawaan dua email per jam per proyek tanpa SMTP khusus pada endpoint auth yang mengirim email. Rencana seporsee menggunakan email yang dikirim Fastify melalui adapter sendiri. Google Sign-In Android memakai [Google Auth Platform dan Credential Manager](auth.md#google-langsung-dari-aplikasi-android). Keberadaan layanan login ini tidak mensyaratkan penggunaan Firebase Auth. [Supabase Auth rate limits](https://supabase.com/docs/guides/auth/rate-limits)

Sebagai perkiraan kapasitas, 100 entri/hari × 10 hari × 300 KB foto dan thumbnail per entri ≈ 300 MB objek aktif. Sisakan ruang untuk draft, PDF, antrean pembersihan, dan variasi ukuran. Egress bertambah saat foto diunduh ulang; utamakan salinan lokal. Pantau ukuran DB, jumlah permintaan email, kuota storage, latensi startup, serta waktu cleanup.

## Dari lokal ke staging

1. Jalankan PostgreSQL dan SeaweedFS node tunggal dengan volume terpisah. Bind mount `api/.local/uploads/` sebagai volume data SeaweedFS untuk development. Gunakan S3 put/get/head/delete dari Fastify. Mailpit menerima SMTP uji, biasanya di port 1025 dengan UI 8025. Pin image dan isolasi database, bucket serta volume CI agar pengujian tidak mengubah data development. [SeaweedFS](https://github.com/seaweedfs/seaweedfs) · [Mailpit](https://mailpit.axllent.org/docs/install/)
2. Jalankan migrasi dari root terhadap database lokal. Gunakan data sintetis dan fake provider untuk tes harian. Uji PostgreSQL, store S3 lokal dan Mailpit nyata dalam suite integrasi. Ketika akun staging tersedia, jalankan suite adapter yang sama pada bucket khusus uji, SMTP/API email yang dipilih, serta OIDC Android. Catat perintah yang benar-benar tersedia saat irisan fondasi selesai.
3. Jika memakai Supabase, pilih PostgreSQL direct jika jaringan host mendukungnya. Gunakan shared pooler mode session jika Fastify perlu IPv4. Jalankan migrasi melalui koneksi direct atau session yang sudah diuji, dengan TLS dan verifikasi identitas server/CA. Pisahkan role runtime, migrasi, dan backup. [Pooling PostgreSQL Supabase](https://supabase.com/docs/guides/database/connecting-to-postgres/pooling-and-limits) · [SSL Supabase](https://supabase.com/docs/guides/platform/ssl-enforcement)
4. Buat bucket R2 privat untuk media dan pengetahuan. Pisahkan bucket dan token staging dari production. Uji kontrak adapter yang sama di SeaweedFS dan R2, termasuk expiry dan penghapusan. Host publik API tetap terpisah dari endpoint S3 R2. [Cloudflare R2 S3 API](https://developers.cloudflare.com/r2/api/s3/api/) · [Presigned URL R2](https://developers.cloudflare.com/r2/api/s3/presigned-urls/)

## Konfigurasi yang direncanakan

| Batas | Konfigurasi server yang disiapkan saat implementasi |
| --- | --- |
| HTTP | `HOST`, `PORT`, `APP_TIMEZONE`, URL publik yang dikonfigurasi, proxy tepercaya, timeout, limit body, dan pengaturan akses Swagger. |
| PostgreSQL | `DATABASE_URL`, koneksi migrasi terpisah, mode verifikasi TLS/CA, `DB_POOL_MAX`, dan timeout. |
| Storage | Endpoint, region, mode path-style bila perlu, kredensial S3 terbatas, bucket media, dan bucket knowledge. |
| Email | `EMAIL_TRANSPORT=smtp` untuk Mailpit atau `EMAIL_TRANSPORT=resend` untuk Resend HTTPS, `EMAIL_FROM`, `SMTP_HOST`/`SMTP_PORT` di lokal atau `RESEND_API_KEY` di server yang memakai Resend. |
| Google dan sesi | `GOOGLE_SERVER_CLIENT_ID`, secret pengelolaan sesi dan digest OTP yang berbeda, masa hidup token, dan batas percobaan. Hanya OAuth Client ID yang dibutuhkan klien Android. |
| DeepSeek dan pekerjaan | `DEEPSEEK_API_KEY`, model dan timeout, interval cleanup, serta kredensial khusus jika scheduler memanggil endpoint internal. |

Validasi variabel yang diperlukan di startup. Untuk pengembangan, gunakan env lokal yang diabaikan Git. Di staging/produksi, gunakan secret storage provider. Isi `.env.example` hanya setelah variabel terkait diterima kode. Startup produksi harus gagal jelas jika konfigurasi keamanan belum lengkap.

## Runbook deploy, migrasi, dan rollback

1. Bangun artefak Node/container dari commit dan lockfile yang sama. Jalankan sebagai proses non-root, bind `0.0.0.0` di host container dan gunakan `PORT` dari platform. Artefak memisahkan perintah server, migrasi, dan eksekusi satu batch cleanup. TLS dipasang pada ingress yang dikonfigurasi. Terapkan [gerbang verifikasi](quality.md).
2. Siapkan PostgreSQL managed, bucket R2 privat, Resend sender, Google OAuth, serta secret. Jalankan migrasi sekali sebagai pekerjaan terpisah. Setelah readiness lulus, uji origin dan route Cloudflare dengan fixture. Pasang scheduler independen dari trafik, misalnya cron host atau scheduled job provider yang menjalankan mode cleanup pada artefak yang sama. Untuk rilis, buktikan scheduler tetap berjalan saat API sepi atau terganggu dan kunci akses trigger internal.
3. Untuk pindah provider, uji konfigurasi target dengan image yang sama. Migrasikan PostgreSQL melalui backup/restore yang tervalidasi dan salin objek aktif dengan manifest key, ukuran, checksum bila tersedia, dan tenggat asli. Bekukan write selama cutover bila diperlukan, verifikasi jumlah entri/media, arahkan traffic, dan uji foto, OTP, Google, serta cleanup di target. Hindari menghidupkan kembali foto kedaluwarsa dari backup.
4. Gunakan migrasi yang kompatibel dengan versi aplikasi sebelumnya selama cutover. Bila perlu rollback, jalankan kembali image yang telah lolos dan ubah traffic setelah verifikasi konsistensi data. Tetapkan prosedur restore, batas kehilangan data dan waktu pemulihan sebelum pilot. Catat hasil uji restore pada database/bucket yang terisolasi.
