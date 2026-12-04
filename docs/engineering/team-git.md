# Kolaborasi dan GitHub

| Branch | Pemakaian |
| --- | --- |
| `rafi` | Rafi push pekerjaannya, lalu buka PR ke `development`. |
| `melia` | Melia push pekerjaannya, lalu buka PR ke `development`. |
| `hasan` | Hasan push pekerjaannya, lalu buka PR ke `development`. |
| `development` | Integrasi melalui PR yang ditinjau pemilik repo. |
| `main` | Branch utama. Pemilik membuka PR promosi dari `development`. |

## Mulai dan sinkronkan pekerjaan

Contoh untuk Melia. Ganti `melia` dengan `hasan` atau `rafi` sesuai pemilik branch.

```bash
git clone https://github.com/muhammadrafifatihulihsan/seporsee.git
cd seporsee
git switch melia
git status --short --branch
```

Untuk clone yang sudah memakai riwayat terbaru, jalankan `git fetch --prune origin` lalu `git merge --ff-only origin/melia` sebelum menggabungkan `origin/development` ke branch kerja. Ganti `melia` sesuai branch aktif. Jika Git melaporkan divergensi setelah pemilik menata ulang branch, ikuti langkah pemulihan di bawah.

Pada awal sesi agen, minta agen membaca `AGENTS.md`, menyebut branch aktif dan tujuan PR, lalu membaca spesifikasi dan skill terkait. Contoh instruksi pembuka:

> Baca AGENTS.md. Kerjakan hanya ruang lingkup issue ini di branch melia. Buat commit lokal tiap perubahan logis yang sudah diverifikasi, laporkan hasil tes, dan tunggu izin untuk push.

Periksa tahap kerja dengan `git diff`, jalankan pemeriksaan terkait, stage jalur yang dikerjakan dengan `git add -- <jalur>`, lalu tinjau `git diff --cached` sebelum commit. Gunakan pesan seperti `docs: jelaskan alur validasi porsi`. Setelah siap, jalankan `git push origin melia` dan pilih `base: development` saat membuka PR. Biarkan satu PR aktif per branch agar commit berikutnya hanya masuk ke PR yang dimaksud. Gunakan merge commit untuk mempertahankan riwayat commit lokal. Sinkronkan lagi dengan `origin/development` sebelum tugas berikutnya.

Pisahkan perubahan yang bisa ditinjau dan diverifikasi sendiri. Misalnya, buat commit terpisah untuk impor paket skill dari upstream, perubahan kebijakan GitHub, dan pembaruan dokumentasi produk. Sertakan tes, migrasi, atau dokumentasi yang diperlukan agar perubahan terkait tetap utuh dalam commit yang sama.

## Atribusi commit

Gunakan identitas Git kontributor manusia. Jika Rafi ikut menulis perubahan yang masuk ke commit, tambahkan trailer berikut pada commit tersebut. Pisahkan trailer dari isi pesan commit dengan satu baris kosong.

```text
Co-authored-by: Rafi <238450311+muhammadrafifatihulihsan@users.noreply.github.com>
```

Gunakan kode dan dokumen yang ditulis bersama sebagai dasar atribusi. Catat masukan yang sebatas review atau persetujuan di PR. Dilarang menambah trailer co-author untuk agen AI. [Panduan atribusi GitHub](https://docs.github.com/en/pull-requests/how-tos/commit-changes/creating-a-commit-with-multiple-authors)

## Cek worktree sebelum menutup tugas

Jalankan perintah berikut ketika mulai dan setelah commit terakhir untuk setiap tugas. Jalankan dari worktree yang dipakai untuk tugas tersebut.

```bash
git status --porcelain=v1 --untracked-files=all
git log -1 --oneline
```

Tandai tugas selesai hanya setelah pemeriksaan yang relevan lulus, perubahan tugas sudah di-commit secara lokal, dan perintah status keluar dengan kode 0 tanpa keluaran. Laporkan SHA commit terakhir dan hasil cek status. Status bersih tetap bisa diperoleh sebelum push.

Jika worktree sudah berisi perubahan milik pengguna atau tugas lain, pertahankan file tersebut dan gunakan worktree bersih yang sesuai bila tersedia. Jika tidak bisa, laporkan kondisi yang menghalangi penutupan tugas. Jangan pindahkan, hapus, sembunyikan, atau ikut commit perubahan lain demi mengosongkan status. GitHub memeriksa commit yang sudah dikirim. Kebersihan worktree diperiksa secara lokal.

## Pulihkan clone sebelum penataan ulang branch

1. Pertahankan folder clone lama. Cek perubahan dengan `git status --short --branch` dan catat SHA commit pekerjaan yang masih diperlukan dengan `git log --oneline`.
2. Dari luar folder clone lama, jalankan `git clone https://github.com/muhammadrafifatihulihsan/seporsee.git seporsee-baru`. Masuk ke `seporsee-baru` dan pindah ke branch yang ditugaskan.
3. Jika ada pekerjaan yang perlu dibawa, gunakan perubahan tugas itu saja. Pindahkan edit yang belum di-commit secara selektif. Untuk commit lokal, tambahkan clone lama sebagai remote lokal, fetch, lalu cherry-pick SHA commit tugas satu per satu. Tinjau diff dan jalankan pemeriksaan sebelum push.

Gunakan clone baru untuk pekerjaan berikutnya agar riwayat bootstrap lama tetap terpisah. Jika muncul konflik ketika memindahkan pekerjaan, selesaikan di branch kerja milikmu.

## Aturan bersama dan pengaturan klien

Buka [AGENTS.md](../../AGENTS.md) untuk aturan kerja dan [alur pengembangan](development-workflow.md#alat-agen) untuk menemukan skill atau mengaktifkan integrasi lokal jika diperlukan.

## Proteksi GitHub

- `main` adalah default. Di `main` dan `development`, satu ruleset membatasi hak perubahan branch ke akun Rafi. Ruleset terpisah tanpa pengecualian admin mewajibkan PR, pemeriksaan `PR branch route`, dan penyelesaian percakapan review. Ruleset tersebut juga melarang force push dan penghapusan.
- `CODEOWNERS` meminta review Rafi pada PR kontributor. Rafi meninjau kontribusi sebelum merge. Jumlah persetujuan formal minimum adalah nol agar Rafi dapat menggabungkan PR buatannya sendiri setelah pemeriksaan wajib lulus. [Panduan ruleset GitHub](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/creating-rulesets-for-a-repository)
- Pemeriksaan arah PR memakai metadata event. Required check menahan merge ketika base dan head tidak sesuai. GitHub masih dapat menerima pembukaan PR dengan base yang keliru. Tinjau perubahan workflow sebelum memberi persetujuan, karena PR dapat mengubah workflow yang dijalankannya.
- Hak Write di repo personal memberi akses push umum pada branch yang tidak dilindungi. Kepemilikan branch kerja mengikuti tabel di atas. Pemeriksaan PR dari `rafi` juga memverifikasi akun pembuat PR.
- Instruksi agen mengatur kapan harus membuat commit lokal. GitHub dapat memeriksa commit yang dikirim dan review PR, sementara keputusan membuat commit di komputer kontributor berada di sesi kerja mereka.

[Dokumentasi proteksi GitHub](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets)
