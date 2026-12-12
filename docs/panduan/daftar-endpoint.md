# Daftar Lengkap 52 Endpoint API & Pemetaan Layar

Base URL lokal: `http://127.0.0.1:8888` · Produksi: `https://api.rafitesting.cloud` · OpenAPI interaktif: `/docs` & `/docs/json`.

**Autentikasi**:
- `Publik` = tanpa token
- `Bearer` = header `Authorization: Bearer <accessToken>`
- `Operator` = header `x-operator-token: <OPERATOR_API_KEY>`
- `Receipt` = header `x-deletion-receipt: <receiptToken>`

---

## 1. Status, Legal, & Dokumentasi (4)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `GET` | `/` | Publik | Status root bootstrap layanan. |
| `GET` | `/health` | Publik | Liveness probe (tetap `200` walau DB mati). |
| `GET` | `/ready` | Publik | Readiness probe (cek koneksi PostgreSQL). |
| `GET` | `/v1/legal/current` | Publik | Ambil versi aktif Syarat & Kebijakan Privasi (`Asia/Jakarta`). |

## 2. Autentikasi Email, Sesi, & Pemulihan Sandi (9)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `POST` | `/v1/auth/register` | Publik | Daftar email + kirim OTP 6 digit (sandi 15–128 char, anti sandi bocor). |
| `POST` | `/v1/auth/email/verify` | Publik | Verifikasi OTP sekali pakai → aktifkan akun + terbitkan sesi. |
| `POST` | `/v1/auth/email/resend` | Publik | Kirim ulang OTP secara idempoten (`operationId`, cooldown 60 dtk). |
| `PATCH` | `/v1/auth/email/address` | Publik | Ganti email pendaftaran tertunda (`operationId`), persetujuan legal tetap terjaga. |
| `POST` | `/v1/auth/login` | Publik | Login email + kata sandi (throttle 30/asal & 6/alamat per 15 mnt). |
| `POST` | `/v1/auth/refresh` | Publik | Rotasi `refreshToken` (deteksi reuse otomatis mencabut sesi). |
| `POST` | `/v1/auth/logout` | Bearer | Cabut sesi aktif perangkat saat ini (`204`). |
| `POST` | `/v1/auth/password/reset-requests` | Publik | Antrekan email pemulihan kata sandi (respons netral `202`). |
| `POST` | `/v1/auth/password/resets` | Publik | Konfirmasi token reset sekali pakai + cabut semua sesi lama (`204`). |

## 3. Google Sign-In Native Android (3)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `POST` | `/v1/auth/google/challenges` | Publik | Terbitkan nonce sekali pakai (TTL 5 mnt, throttle 30/15 mnt per asal). |
| `POST` | `/v1/auth/google` | Publik | Verifikasi Google ID token + nonce (`409 ACCOUNT_LINK_REQUIRED` jika email bentrok). |
| `POST` | `/v1/auth/google/link` | Bearer | Tautkan identitas Google ke akun aktif setelah login. |

## 4. Profil, Preferensi, Foto Tersimpan, & Hapus Akun (8)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `GET` | `/v1/me` | Bearer | Baca profil, fokus, alergi, gaya bahasa, `onboardingStep` (`1`–`4`), `hasPassword`, dan `googleLinked`. |
| `PATCH` | `/v1/me/profile` | Bearer | Ubah nama panggilan (`nickname`). |
| `PATCH` | `/v1/me/preferences` | Bearer | Ubah fokus, alergi, gaya penjelasan, visibilitas beranda, atau tahap onboarding. |
| `GET` | `/v1/me/data-summary` | Bearer | Ringkasan jumlah entri jurnal, foto aktif, tanggal kedaluwarsa terdekat, dan jumlah percakapan. |
| `GET` | `/v1/me/media` | Bearer | Daftar foto privat aktif milik akun (`?limit=1..50`). |
| `DELETE` | `/v1/me/media` | Bearer | Hapus massal semua foto privat di server tanpa menghapus data gizi jurnal. |
| `POST` | `/v1/me/deletions` | Bearer | Hapus akun permanen (konfirmasi `HAPUS AKUN` + sandi/verifikasi → `receiptToken`). |
| `GET` | `/v1/me/deletions/status` | Receipt | Cek status penghapusan akun (`pending` / `completed`) lewat header struk. |

## 5. Katalog Pangan & Pemindaian Label / Hidangan (5)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `GET` | `/v1/catalog/foods` | Bearer | Cari katalog pangan terkurasi berstatus `published` (`?q=&preparation=&limit=`). |
| `POST` | `/v1/scans` | Bearer | Buat draf pemindaian `kind: "label"` atau `kind: "meal"` (kandidat vision/katalog). |
| `POST` | `/v1/scans/label-analysis` | Bearer | Baca angka gizi dan komposisi dari foto draf milik akun untuk diperiksa sebelum konfirmasi. |
| `GET` | `/v1/scans/{id}` | Bearer | Baca revisi aktif atau revisi historis tertentu (`?revision=N`). |
| `POST` | `/v1/scans/{id}/confirmations` | Bearer | Konfirmasi revisi (`expectedRevision`) → kalkulasi gizi deterministik tanpa panggil vision ulang. |

## 6. Jurnal, Sinkronisasi, & Beranda (9)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `POST` | `/v1/journal-entries` | Bearer | Simpan hasil scan terkonfirmasi ke jurnal secara idempoten (`saveId`, kunci retensi foto 10 hari). |
| `GET` | `/v1/journal-entries` | Bearer | Daftar riwayat entri jurnal milik akun dengan cursor pagination (`?cursor=&limit=`). |
| `GET` | `/v1/journal-entries/sync` | Bearer | Sinkronisasi lintas perangkat berbasis `change_seq` (`?after=0&limit=`) + daftar tombstone & foto terhapus. |
| `GET` | `/v1/journal-entries/{id}` | Bearer | Detail satu entri jurnal (data gizi tetap ada meski foto >10 hari sudah kedaluwarsa). |
| `PATCH` | `/v1/journal-entries/{id}` | Bearer | Edit waktu makan / revisi scan dengan optimistic locking (`expectedVersion`). |
| `POST` | `/v1/journal-entries/{id}/removals` | Bearer | Hapus sementara entri dari riwayat & Beranda (bisa undo 5 menit). |
| `POST` | `/v1/journal-entries/{id}/restorations` | Bearer | Batalkan penghapusan sementara dalam jendela 5 menit. |
| `DELETE` | `/v1/journal-entries/{id}` | Bearer | Hapus permanen entri + catat tombstone (`?expectedVersion=N`). |
| `GET` | `/v1/home` | Bearer | Ringkasan gizi hari ini (`Asia/Jakarta`), tren 7 hari, dan 5 entri terbaru. |

## 7. Media Privat Retensi 10 Hari (3)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `POST` | `/v1/media/uploads` | Bearer | Unggah `image/jpeg` atau `image/png` (EXIF lokasi otomatis dibersihkan; `?purpose=scan_draft\|journal_photo`). |
| `GET` | `/v1/media/{id}/content` | Bearer | Unduh foto privat pemilik (`404` akun lain, `410` jika >10 hari/dihapus). |
| `DELETE` | `/v1/journal-entries/{id}/media` | Bearer | Hapus foto satu entri lebih awal tanpa menghapus data gizinya. |

## 8. Pengetahuan RAG PDF (4)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `GET` | `/v1/knowledge/documents` | Bearer | Daftar dokumen pengetahuan gizi berstatus `published`. |
| `GET` | `/v1/knowledge/search` | Bearer | Pencarian full-text RAG (`?q=&limit=`) beserta nomor halaman & `citationKey`. |
| `POST` | `/v1/internal/knowledge/versions/{id}/publish` | Operator | Terbitkan versi PDF `in_review` agar masuk indeks RAG. |
| `POST` | `/v1/internal/knowledge/versions/{id}/revoke` | Operator | Cabut versi PDF agar langsung hilang dari pencarian RAG. |

## 9. Asisten Gizi AI & Real-Time Streaming SSE (7)

| Method | Path | Auth | Fungsi Singkat |
| --- | --- | --- | --- |
| `POST` | `/v1/conversations` | Bearer | Mulai percakapan mode `consultation` atau `comparison` (bisa tautkan `scanId` / `journalEntryId`). |
| `GET` | `/v1/conversations` | Bearer | Daftar percakapan milik akun (`?limit=1..50`). |
| `GET` | `/v1/conversations/{id}` | Bearer | Detail percakapan, seluruh pesan, dan usulan preferensi. |
| `DELETE` | `/v1/conversations/{id}` | Bearer | Hapus percakapan milik akun (`204`). |
| `POST` | `/v1/conversations/{id}/messages` | Bearer | Kirim pesan (multi-turn 6 pesan terakhir + `confirmedPreferences`) & terima jawaban JSON tervalidasi (sitasi, tabel 4 baris, alergi). |
| `POST` | `/v1/conversations/{id}/messages/stream` | Bearer | **Streaming real-time via SSE** (`text/event-stream`, timeout 30 dtk): event `status` → `delta` → `done` / `error`. |
| `POST` | `/v1/conversations/{id}/preference-proposals/{proposalId}/resolve` | Bearer | Konfirmasi (`confirm`) atau tolak (`dismiss`) saran preferensi dari obrolan. |

---

## Pemetaan Cepat ke 18 Layar Desain (`00`–`17`)

- **`00` Component Sheet**: komponen UI bersama (bukan layar rute)
- **`01`–`02` Splash & Mulai (`01-splash-screen`, `02-getting-started`)**: `/health`, `/v1/me` (restore sesi + `onboardingStep`)
- **`03`–`06` Daftar, OTP, Masuk, & Ketentuan Privasi**: `/v1/legal/current`, `/v1/auth/*` (register, verify, resend, address, login, google/challenges, google, password)
- **`07`–`09` Onboarding 1–3 (Fokus, Alergi, Gaya Belajar)**: `/v1/me`, `/v1/me/preferences` (`onboardingStep` 1 → 4)
- **`10` Beranda**: `/v1/home`, `/v1/me`
- **`11` Asisten Gizi AI & Perbandingan**: `/v1/conversations*` (termasuk `/messages/stream` SSE), `/v1/knowledge/*`
- **`12`–`15` Kamera, Konfirmasi Porsi, Hasil Estimasi, & Label Gizi**: `/v1/media/uploads`, `/v1/catalog/foods`, `/v1/scans*`, `/v1/journal-entries`
- **`16` Riwayat & Detail**: `/v1/journal-entries*`, `/v1/media/{id}/content`, `/v1/journal-entries/{id}/media`
- **`17` Profil Saya**: `/v1/me*` (termasuk `GET/DELETE /v1/me/media`, `data-summary`, `deletions`), `/v1/auth/google/link`, `/v1/auth/logout`, `/v1/legal/current`
