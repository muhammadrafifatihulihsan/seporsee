# Asisten Gizi

## Purpose

Menyediakan konsultasi dan perbandingan gizi terstruktur yang memakai sumber dan konteks pengguna secara proporsional.

## ADDED Requirements

### Requirement: Konsultasi dan perbandingan

Asisten SHALL menyediakan mode konsultasi dan perbandingan, menerima pesan serta lampiran yang lolos alur scan, dan melanjutkan percakapan dari pesan, hasil scan, atau entri Riwayat yang dapat diakses pengguna.

#### Scenario: Bertanya dari entri tanpa foto server
- **WHEN** pengguna memilih Tanya AI pada entri miliknya setelah foto kedaluwarsa
- **THEN** Asisten dapat memakai versi hasil dan data konsumsi yang dipilih tanpa mengunggah ulang foto

#### Scenario: Membandingkan makanan
- **WHEN** pengguna meminta perbandingan
- **THEN** respons menyajikan tabel dengan basis dan satuan yang sebanding atau menjelaskan perbedaan basis yang tidak dapat disetarakan

#### Scenario: Mengalami kegagalan penyedia
- **WHEN** penyedia gagal atau respons tidak bisa digunakan
- **THEN** aplikasi mempertahankan pesan, menyediakan percobaan ulang yang aman, dan tidak menampilkan respons yang belum tervalidasi sebagai hasil akhir

### Requirement: Personalisasi berdasarkan bukti

Asisten SHALL memakai konteks yang relevan dengan pertanyaan. Preferensi eksplisit dan permintaan terkini SHALL dipertimbangkan bersama pola jurnal yang cukup didukung. Preferensi jangka panjang yang hanya muncul dari percakapan SHALL meminta konfirmasi sebelum disimpan ke profil.

#### Scenario: Ada camilan manis yang berulang
- **WHEN** pengguna meminta ide camilan dan jenis bercita rasa manis berulang pada catatan terbaru yang memadai
- **THEN** Asisten dapat menawarkan pilihan yang relevan dan menyatakan bahwa konteksnya berasal dari catatan yang tersedia

#### Scenario: Catatan kurang atau permintaan terkini berbeda
- **WHEN** bukti kebiasaan kurang atau pengguna meminta pilihan lain
- **THEN** Asisten meminta preferensi atau mengikuti permintaan saat ini tanpa menyatakan pola yang tidak didukung

#### Scenario: Pengguna menyatakan keinginan sesaat
- **WHEN** pengguna mengatakan hari ini ingin makanan manis
- **THEN** konteks dapat dipakai dalam konsultasi itu dan preferensi jangka panjang baru disimpan setelah persetujuan

### Requirement: Jawaban terverifikasi dan kendali tindakan

Asisten SHALL menggunakan angka serta sitasi yang disediakan sistem, menyatakan ketidakpastian, dan menerapkan batas edukasi gizi. Pengambilan data SHALL dibatasi pada akun yang sah. Respons model SHALL tidak langsung mengubah jurnal.

#### Scenario: Ada alergen atau komposisi belum diketahui
- **WHEN** kandidat memuat alergen yang tercatat atau bukti bahan tidak cukup
- **THEN** sistem menyaring kandidat yang diketahui bermasalah dan menjelaskan keterbatasan bahan yang belum diketahui

#### Scenario: Angka atau kutipan tidak didukung
- **WHEN** respons model membawa angka atau referensi yang tidak sesuai hasil retrieval atau perhitungan
- **THEN** sistem menyaring atau mengganti bagian tersebut sebelum ditampilkan, atau mengembalikan status yang dapat dipulihkan

#### Scenario: Pesan meminta penulisan atau akses data lain
- **WHEN** pesan, OCR, lampiran atau keluaran model mencoba membaca data akun lain atau mengubah Riwayat
- **THEN** backend menolak akses atau mutasi tersebut dan perubahan entri tetap memerlukan tindakan pengguna yang sah
