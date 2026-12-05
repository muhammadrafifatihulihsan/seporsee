# Jurnal, Riwayat, dan Beranda

## Purpose

Menampilkan konsumsi yang sengaja dicatat, menjaga akses lintas perangkat, dan membatasi pemakaian storage foto server.

## ADDED Requirements

### Requirement: Penyimpanan jurnal eksplisit

Sistem SHALL membuat entri konsumsi hanya setelah pengguna memilih Tambahkan ke Jurnal serta mengonfirmasi jumlah yang dimakan. Entri SHALL merekam waktu konsumsi, jenis makan, porsi, versi hasil, dan sumber. Sistem SHALL menyediakan salinan lokal dan menyinkronkan satu entri per tindakan simpan.

#### Scenario: Memindai atau bertanya tanpa menyimpan
- **WHEN** pengguna melihat hasil, mengubah detail scan, atau bertanya ke Asisten dan meninggalkan alur tanpa menambah jurnal
- **THEN** Riwayat dan ringkasan konsumsi tidak bertambah

#### Scenario: Koneksi putus setelah tombol simpan dipilih
- **WHEN** catatan sudah tercatat di perangkat tetapi pengiriman belum terkonfirmasi
- **THEN** aplikasi menyatakan status menunggu sinkronisasi, menyediakan data lokal, dan pengiriman ulang mengacu ke ID simpan yang sama

### Requirement: Riwayat dan tenggat foto

Server SHALL menyimpan data entri setelah foto kedaluwarsa. Foto jurnal dan turunannya di server SHALL berhenti tersedia dan dihapus pada tenggat 10 hari sejak tindakan simpan. Aplikasi SHALL mengambil foto lokal jika tersedia, lalu foto server yang masih aktif, lalu aset gambar pengganti.

#### Scenario: Foto kedaluwarsa pada ponsel yang menyimpan salinan
- **WHEN** tenggat foto server terlewati dan ponsel masih memiliki foto lokal
- **THEN** entri, foto lokal, detail hasil, dan Tanya AI tetap dapat dibuka
- **AND** sinkronisasi kedaluwarsa tidak menghapus atau mengunggah ulang salinan lokal

#### Scenario: Membuka entri lama di ponsel lain
- **WHEN** pengguna yang sama membuka entri setelah foto server kedaluwarsa dan perangkat tidak menyimpan fotonya
- **THEN** Riwayat menunjukkan gambar pengganti dan tetap menyediakan detail gizi serta konteks Tanya AI

#### Scenario: Mengulang pengiriman atau mengubah data entri
- **WHEN** operasi simpan yang sama dikirim ulang atau porsi dan waktu entri diedit
- **THEN** sistem mempertahankan tenggat foto pertama untuk entri tersebut

#### Scenario: Menghapus foto lebih awal
- **WHEN** pemilik secara eksplisit menghapus foto melalui pengelolaan data
- **THEN** aplikasi dan server menghapus salinan foto yang dikelolanya, menyediakan gambar pengganti dan mempertahankan data entri
- **AND** perangkat lain menghapus salinannya saat menerima perubahan

### Requirement: Penghapusan dan pemulihan jurnal

Sistem SHALL membedakan keluarkan entri yang bisa diurungkan dan penghapusan permanen. Operasi SHALL memperbarui hasil ringkasan dan konteks Asisten.

#### Scenario: Mengurungkan pengeluaran entri
- **WHEN** pengguna mengeluarkan entri dari jurnal dan memilih Urungkan dalam masa pemulihan
- **THEN** entri kembali satu kali dan kalkulasi menjumlahkannya satu kali

#### Scenario: Menghapus hasil secara permanen
- **WHEN** pengguna menyetujui penghapusan hasil tersimpan setelah meninjau dampaknya
- **THEN** hasil, entri dan media yang bergantung padanya terhapus sesuai cakupan yang ditampilkan
- **AND** perangkat lain menerapkan penghapusan saat menyinkronkan data

### Requirement: Ringkasan Beranda

Sistem SHALL menyediakan ringkasan gizi hari ini, tren energi tujuh hari, dan sajian tersimpan terbaru sesuai pengaturan pengguna. Ringkasan SHALL memakai catatan konsumsi, satu kali per entri, dengan tanggal bisnis Asia/Jakarta dan perlakuan terpisah untuk nilai yang tidak diketahui.

#### Scenario: Catatan hanya tersedia di sebagian hari
- **WHEN** jurnal berisi entri pada sebagian hari dalam periode
- **THEN** tren membedakan hari tanpa catatan dari nilai energi yang diketahui
- **AND** Beranda menyatakan ringkasan bersumber dari catatan yang tersedia
