# Akun dan Profil

## Purpose

Mengatur akses prototipe Android, persetujuan dokumen, preferensi pengguna, dan pengelolaan data akun.

## ADDED Requirements

### Requirement: Pendaftaran dan sesi pengguna

Sistem SHALL menyediakan pendaftaran email dan kata sandi dengan OTP enam digit yang dikirim ke alamat email pendaftaran. Daftar dan masuk Google pada Android SHALL menggunakan pemilih akun sistem. Alur inti SHALL memerlukan sesi pengguna. Pendaftaran SHALL mencatat versi dokumen yang diterima pengguna melalui kedua jalur.

#### Scenario: Mengaktifkan akun email
- **WHEN** pengguna mendaftar dan memasukkan OTP sah yang dikirim ke alamat pendaftarannya
- **THEN** sistem mengaktifkan akun, membuka sesi, dan mengarahkan akun baru ke onboarding

#### Scenario: Mengubah alamat atau mengirim ulang OTP
- **WHEN** pengguna mengganti alamat atau berhasil meminta kode baru setelah jeda kirim ulang
- **THEN** sistem membatalkan kode lama, menunjukkan alamat tujuan dan waktu kirim ulang, serta menolak kode kedaluwarsa atau percobaan di atas batas

#### Scenario: Verifikasi identitas Google
- **WHEN** pengguna memilih akun pada pemilih Google Android dan server menerima token identitas yang sah
- **THEN** sistem menyelesaikan pendaftaran atau masuk tanpa OTP email seporsee
- **AND** benturan email dengan identitas yang belum tertaut memerlukan bukti kontrol atas akun yang sudah ada sebelum penautan

#### Scenario: Memulihkan akses akun
- **WHEN** pengguna menjalankan pemulihan kata sandi dengan bukti verifikasi yang sah
- **THEN** tautan atau kode pemulihan hanya dapat digunakan sekali dan sesi lama yang terdampak dicabut

#### Scenario: Membuka aplikasi dengan sesi yang pernah disimpan
- **WHEN** pengguna kembali membuka aplikasi
- **THEN** aplikasi mengikuti status sesi, email, dan onboarding yang tersedia, serta membedakan sesi kedaluwarsa dari jaringan yang sedang gagal

### Requirement: Onboarding dan preferensi

Sistem SHALL menyediakan pengisian progresif untuk fokus gizi, alergi, gaya penjelasan, dan visibilitas ringkasan Beranda. Pengguna SHALL dapat melewati pilihan opsional dan memperbaruinya di Profil.

#### Scenario: Menyimpan pilihan fokus dan alergi
- **WHEN** pengguna memilih beberapa fokus, menambah atau membuang bahan alergi sendiri, atau memilih Tidak ada
- **THEN** sistem menyimpan semua pilihan yang sah dan membedakan belum diisi, tidak ada alergi yang dilaporkan, dan daftar alergi

#### Scenario: Mematikan ringkasan Beranda
- **WHEN** pengguna mematikan ringkasan di preferensi
- **THEN** ringkasan dan tren Beranda disembunyikan tanpa menghapus catatan atau menutup akses ke Riwayat

### Requirement: Kendali akun dan data

Sistem SHALL menyediakan akses ke dokumen legal berversi, pengubahan identitas yang diizinkan, pengelolaan foto dan data, keluar, serta penghapusan akun setelah peninjauan dampak dan konfirmasi akhir.

#### Scenario: Keluar dari akun
- **WHEN** pengguna memilih Keluar
- **THEN** sesi perangkat dicabut dan akun lain di perangkat tidak dapat melihat salinan lokal milik akun sebelumnya

#### Scenario: Membatalkan penghapusan akun
- **WHEN** pengguna membatalkan sebelum konfirmasi akhir
- **THEN** akun dan data tetap dapat diakses seperti sebelumnya

#### Scenario: Mengonfirmasi penghapusan akun
- **WHEN** pengguna mengonfirmasi penghapusan dengan sesi yang masih sah dan verifikasi ulang yang berlaku
- **THEN** sistem mencabut sesi, memulai penghapusan data akun beserta turunannya, dan menyatakan hasil atau status tertunda secara akurat
