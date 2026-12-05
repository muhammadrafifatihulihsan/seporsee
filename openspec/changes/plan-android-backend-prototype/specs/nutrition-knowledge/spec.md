# Pengetahuan dan Evaluasi Gizi

## Purpose

Menyediakan referensi gizi yang terlacak dan jalur perbaikan kualitas berdasarkan koreksi serta contoh uji.

## ADDED Requirements

### Requirement: Impor dokumen yang ditinjau

Sistem SHALL menyediakan jalur internal untuk menerima, mengekstrak, dan meninjau PDF. Metadata SHALL menyimpan penerbit, versi, halaman, dan status. Dokumen penjelasan yang disetujui dapat dipakai retrieval dan data komposisi yang telah diverifikasi dapat diterbitkan ke katalog terstruktur.

#### Scenario: Dokumen belum ditinjau atau pembacaan bermasalah
- **WHEN** PDF masuk tanpa verifikasi atau halaman tidak dapat dibaca dengan andal
- **THEN** materi berada di tahap tinjauan dan tidak disajikan sebagai sumber aktif

#### Scenario: Sumber diperbarui atau dicabut
- **WHEN** reviewer mengganti sumber aktif atau menandai regulasi dicabut
- **THEN** jawaban baru memakai versi yang sesuai dan versi yang lama tidak disajikan sebagai aturan terkini
- **AND** versi sumber untuk hasil tersimpan tetap dapat ditelusuri

### Requirement: Versi data katalog dan asal nilai

Setiap entri nutrisi SHALL mempertahankan identitas makanan, kondisi atau pengolahan yang relevan, zat gizi, satuan, basis berat atau sajian, serta versi sumber. Publikasi baru SHALL dapat ditinjau sebelum dipakai untuk hasil baru.

#### Scenario: Dua entri bernama sama memiliki kondisi berbeda
- **WHEN** katalog berisi bahan mentah dan hidangan matang dengan nama yang mirip
- **THEN** versi, kondisi, dan basis tetap dapat dibedakan saat menghitung atau membandingkan

### Requirement: Evaluasi dan penggunaan ulang yang terkendali

Sistem SHALL mempertahankan asal kandidat model, koreksi pengguna, sumber terverifikasi, serta versi pipeline secara terpisah. Pemakaian data lintas pengguna untuk evaluasi dan pelatihan SHALL mengikuti tujuan dan dasar pemrosesan yang ditetapkan serta ketentuan retensi media.

#### Scenario: Kandidat model dikoreksi
- **WHEN** pengguna mengganti identitas atau nilai yang dideteksi
- **THEN** kandidat dan koreksi dapat diukur secara terpisah dengan status peninjauannya
- **AND** tebakan mentah tidak otomatis diterbitkan sebagai fakta katalog atau RAG

#### Scenario: Menyiapkan kumpulan evaluasi
- **WHEN** tim mengambil contoh yang layak untuk evaluasi atau pengembangan
- **THEN** contoh memakai data seperlunya, memiliki asal dan izin penggunaan sesuai kebijakan, dan dapat dipisahkan dari contoh untuk penyetelan
- **AND** foto jurnal yang mencapai tenggat tidak tersalin kembali ke koleksi evaluasi
