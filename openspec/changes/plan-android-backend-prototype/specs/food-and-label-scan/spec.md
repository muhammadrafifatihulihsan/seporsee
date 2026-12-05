# Scan Hidangan dan Label

## Purpose

Menerima foto hidangan siap santap atau label gizi, lalu menghasilkan estimasi yang dapat dikoreksi dan ditelusuri.

## ADDED Requirements

### Requirement: Pemeriksaan sebelum unggah

Aplikasi SHALL memeriksa foto dari kamera, galeri, dan kamera Asisten sebelum unggah. Foto SHALL masuk jalur hidangan jika pemeriksaan objek memberi sinyal makanan dan jalur label yang dipilih atau terdeteksi tidak berlaku. Bukti tabel gizi yang cukup SHALL mengarahkan foto ke jalur label. Aplikasi SHALL menahan unggahan jika kedua jalur tidak memenuhi pemeriksaan.

#### Scenario: Foto hidangan lolos pemeriksaan
- **WHEN** perangkat mendeteksi objek makanan dan pengguna memilih Analisis dengan AI setelah mengisi detail
- **THEN** aplikasi mengirim foto yang telah diperkecil dan dikompresi beserta detail yang telah ditinjau
- **AND** model vision mengembalikan kandidat identitas dan komponen untuk diperiksa pengguna

#### Scenario: Kemasan dan tabel gizi terdeteksi
- **WHEN** teks gambar memiliki bukti tabel gizi berupa penanda struktur serta baris zat gizi dengan angka dan satuan yang sesuai
- **THEN** aplikasi membuka hasil OCR untuk diperiksa pengguna
- **AND** analisis label awal dapat berjalan dengan data terstruktur saja

#### Scenario: Foto buram atau teks label penting belum terbaca
- **WHEN** pemeriksaan tidak menemukan kecocokan atau bagian label penting masih tidak terbaca setelah pemrosesan gambar yang layak
- **THEN** aplikasi menjelaskan cara mengambil ulang foto dan menahan unggahan analisis

#### Scenario: Pemeriksaan gagal dijalankan
- **WHEN** izin kamera ditolak atau pemeriksaan perangkat belum siap
- **THEN** aplikasi menjelaskan kondisi yang sebenarnya dan menyediakan pemulihan yang sesuai seperti galeri, mencoba ulang, atau membuka pengaturan izin

### Requirement: Koreksi hidangan sebelum kalkulasi

Sistem SHALL mengizinkan pengguna memeriksa dan mengoreksi nama, komponen, porsi, serta cara olah sebelum memakai estimasi sebagai hasil terkonfirmasi. Porsi SHALL mendukung kecil, sedang, besar, atau gram. Dikte SHALL menghasilkan deskripsi opsional yang dapat diedit.

#### Scenario: Mengoreksi hidangan campuran
- **WHEN** sistem mengusulkan komponen yang salah atau melewatkan komponen yang diketahui
- **THEN** pengguna dapat mengganti identitas atau menambah dan membuang komponen sebelum kalkulasi dikonfirmasi

#### Scenario: Dikte gagal
- **WHEN** transkripsi tidak tersedia atau dihentikan
- **THEN** aplikasi mempertahankan deskripsi yang sudah ada dan pengguna dapat melanjutkan dengan mengetik

#### Scenario: Mengubah porsi setelah hasil tampil
- **WHEN** pengguna mengonfirmasi porsi baru
- **THEN** hasil dihitung ulang dari sumber yang cocok dan perubahan diterapkan pada versi hasil yang baru
- **AND** perubahan tersebut tidak mengubah entri jurnal yang sudah tersimpan tanpa tindakan edit pada entri itu

### Requirement: Estimasi bersumber

Setiap nilai gizi SHALL dapat ditelusuri ke data komposisi terstruktur, label yang telah dikoreksi pengguna, atau resep yang dapat dijelaskan. Hasil SHALL menyatakan basis satuan, porsi, asumsi, dan keterbatasan.

#### Scenario: Sumber cukup untuk menghitung hidangan
- **WHEN** entri makanan dan porsi terkonfirmasi cocok dengan catatan komposisi
- **THEN** hasil menyediakan nilai energi, makro, dan zat gizi lain yang tersedia dengan unit dan sumbernya
- **AND** rentang dan label kualitatif hanya ditampilkan jika dasar penilaiannya tersedia

#### Scenario: Sumber atau porsi belum memadai
- **WHEN** suatu nilai tidak dapat dihitung dari data yang layak
- **THEN** nilai ditandai tidak tersedia dan kelengkapan hasil dijelaskan

### Requirement: Konfirmasi label dan basis konsumsi

Sistem SHALL menyediakan koreksi per kolom atau sekaligus serta membedakan nilai per sajian, per kemasan, dan porsi yang dikonsumsi. Ringkasan per kemasan SHALL bergantung pada basis angka dan jumlah sajian yang diketahui.

#### Scenario: Menyimpan satu sajian dari kemasan berisi empat
- **WHEN** label terkonfirmasi menunjukkan 140 kkal per sajian dan pengguna memilih satu dari empat sajian
- **THEN** sistem dapat menunjukkan 560 kkal per kemasan dan menyimpan 140 kkal untuk konsumsi yang dipilih

#### Scenario: Jumlah sajian belum tersedia
- **WHEN** jumlah sajian per kemasan tidak diketahui
- **THEN** perhitungan per kemasan tidak tersedia dan angka sah per sajian tetap dapat ditampilkan
