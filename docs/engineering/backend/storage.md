# Media, dokumen, dan retensi

File unggahan berada di bucket privat. PostgreSQL menyimpan identitas, pemilik, kaitan dengan entri, jenis media, ukuran, checksum bila diperlukan, status, dan tanggal. Nama file pengguna untuk tampilan disimpan sebagai metadata tervalidasi. Server menentukan object key dari ID opak; email, nama, dan teks makanan tetap di luar path.

## Struktur object key

```text
seporsee-media-<env>/
  drafts/<account-id>/<scan-id>/<media-id>/analysis.<ext>
  journal/<account-id>/<entry-id>/<media-id>/image.<ext>
  journal/<account-id>/<entry-id>/<media-id>/thumbnail.<ext>
seporsee-knowledge-<env>/
  incoming/<document-id>/<upload-id>/source.pdf
  sources/<document-id>/<version-id>/source.pdf
```

Gunakan `dev`, `test`, `staging`, atau `production` pada nama bucket. Prefix adalah organisasi object storage. Untuk development, Compose memasang `api/.local/uploads/` sebagai volume data SeaweedFS. Directory ini diabaikan Git dan dikelola SeaweedFS; akses debugging dilakukan via endpoint S3 lokal agar metadata objek tetap konsisten. Pengujian otomatis memakai volume terisolasi. Di production, objek disimpan di Cloudflare R2 privat. Fastify memakai operasi S3 yang sama melalui konfigurasi endpoint. [Fixture sintetis](../../../assets/illustrations/README.md) tetap bisa dilacak di repo.

## Penerimaan dan akses

1. Android memakai ML Kit sebagai gerbang lokal foto hidangan dan OCR lokal untuk label. Kompres hasil unggah di perangkat setelah OCR atau crop yang relevan. Backend tetap memeriksa otorisasi, magic bytes, jenis terdeteksi, ukuran, dimensi dan jumlah piksel dekode. Alur pertama menerima format gambar yang benar-benar diuji, misalnya JPEG/PNG. Nama, MIME, path, ID objek, dan metadata dari klien selalu diperlakukan sebagai input.
2. Simpan hasil aman secara privat setelah dekode/normalisasi. Hapus metadata lokasi. Batasi alokasi memori dan waktu pemrosesan serta bersihkan objek parsial ketika operasi gagal. Pada prototipe, upload melalui endpoint Fastify yang membatasi ukuran stream mempermudah kontrol. Jika kelak memakai upload langsung, objek berada di staging privat sampai ukuran, pemilik, dan isi telah diverifikasi, lalu difinalisasi.
3. Sebelum memberikan foto, backend mengecek pemilik, status, dan `expiresAt`. Jika memakai presigned GET, masa berlaku harus pendek dan tidak melewati tenggat objek. Untuk penghapusan eksplisit dengan revokasi akses langsung, gunakan endpoint backend yang memeriksa setiap download, atau hapus objek sebelum mengonfirmasi revokasi. Audit perilaku cache pada provider yang dipilih.
4. PDF masuk dari operator melalui jalur internal. Batasi ukuran dan halaman; cek format dan karantina input. Ekstraksi berjalan dengan batas memori/waktu/akses, tanpa menjalankan skrip PDF. Simpan hash dan sumber. Terbitkan hanya setelah tinjauan. Teks yang diekstrak dan isi OCR dipakai sebagai data ketika masuk ke RAG atau model.

## Siklus hidup

| Jenis | Kebijakan |
| --- | --- |
| Foto draft scan | Hapus setelah alur tidak membutuhkan media atau mencapai TTL sementara yang dikonfigurasi. Rekonsiliasi upload yatim, pembatalan, foto ulang, dan operasi yang gagal sebagian. |
| Foto jurnal dan thumbnail | Putus akses server pada tenggat **10 hari sejak Tambahkan ke Jurnal**. Pekerjaan cleanup menghapus setiap objek versi aktif dan salinan server yang tercakup berdasarkan tenggat yang sama. Uji lag penghapusan, retry, kegagalan koneksi, dan perangkat offline. Data entri tetap tersedia. |
| Foto lokal | Simpan di storage persisten aplikasi per akun. Setelah server kedaluwarsa, tampilkan foto lokal, atau gambar pengganti jika file lokal tidak ada. Hapus lokal saat pengguna meminta penghapusan eksplisit dan perangkat menerima perubahan tersebut. |
| PDF pengetahuan | Retensi, revisi, serta penghapusan mengikuti izin sumber dan proses tinjauan. Simpan di bucket terpisah dari data pengguna. |

PostgreSQL menyimpan tenggat asli dan operasi cleanup yang perlu dicoba ulang. Jadwalkan pekerjaan dengan batas batch dan klaim atomik. Anggap objek yang sudah hilang sebagai hasil akhir yang sah dan jangan menghapus entri jurnal akibat penghapusan media. Lifecycle R2 memakai umur objek dan penghapusan fisiknya dapat tertunda. Aturan prefix lifecycle pada bucket media hanya pagar tambahan setelah job cleanup berbasis waktu simpan diuji. Foto berhenti dapat diakses pada tenggat tanpa bergantung pada waktu eksekusi lifecycle. Audit versioning, backup, dan CDN agar salinan media mengikuti retensi. Pisahkan backup gambar dari PDF.

[Kompatibilitas S3 R2](https://developers.cloudflare.com/r2/api/s3/api/) · [Lifecycle R2](https://developers.cloudflare.com/r2/buckets/object-lifecycles/) · [OWASP File Upload](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html) · [Siklus simpan dan hapus di OpenSpec](../../../openspec/changes/plan-android-backend-prototype/design.md#4-siklus-simpan-sinkronisasi-dan-hapus)
