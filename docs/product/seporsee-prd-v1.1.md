# seporsee --- PRODUCT BLUEPRINT & PRODUCT REQUIREMENTS DOCUMENT (PRD)

## Versi 1.1 --- Integrasi Brand dan Penyempurnaan Produk

> **Status dokumen:** Draft konseptual untuk validasi produk\
> **Tanggal penyusunan:** 4 Desember 2026\
> **Nama proyek:** seporsee\
> **Nama brand/aplikasi:** seporsee\
> **Tagline:** Belum ditetapkan; terdapat beberapa usulan awal pada
> Bagian 30.\
> **Logo dan identitas visual:** \[Belum ditentukan\]\
> **Platform utama:** Android\
> **Platform pendukung:** Website\
> **Dokumen ini ditujukan untuk:** Founder, product team, UI/UX
> designer, Android developer, backend developer, AI engineer, tim riset
> nutrisi, dan tim presentasi/investor.

Untuk prototipe Android dengan desain layar 00–17, gunakan [keputusan teknis
dan peta layar](../../openspec/changes/plan-android-backend-prototype/design.md).
Rancangan tersebut mencatat pembaruan untuk gerbang ML Kit, OCR, alur Riwayat,
retensi foto server 10 hari, dikte pada scan, dan personalisasi Asisten.
Keputusan Fastify dan PostgreSQL beserta panduan operasional tersedia pada
[indeks backend](../engineering/backend/README.md).

------------------------------------------------------------------------

# 1. Ringkasan Eksekutif

**SEPORSEE** adalah aplikasi Android berbasis kecerdasan buatan untuk
membantu pengguna mengenali makanan melalui kamera, memahami perkiraan
kandungan gizinya, serta mempelajari informasi pangan dan gizi melalui
satu AI Assistant yang terhubung dengan basis pengetahuan terverifikasi.

Aplikasi tidak hanya berfungsi sebagai pemindai makanan. Produk
menggabungkan tiga pengalaman utama:

1.  **Food Recognition:** pengguna memotret makanan, sistem mengenali
    kemungkinan jenis dan komponen makanan, lalu mencocokkannya dengan
    basis data komposisi pangan.
2.  **Nutrition Intelligence:** aplikasi menampilkan perkiraan kandungan
    gizi berdasarkan identifikasi makanan, porsi, metode pengolahan, dan
    data yang tersedia.
3.  **Personalized Nutrition Learning:** pengguna dapat berdiskusi
    dengan AI Assistant mengenai makanan, zat gizi, perbandingan
    makanan, penyusunan menu, label pangan, pedoman gizi, dan regulasi
    terkait pangan.

Prinsip utama produk adalah menjadikan **AI Food Scanner sebagai fitur
inti**, sementara **AI Assistant menjadi pusat interaksi dan edukasi**.
Pengguna tidak perlu membuka banyak menu untuk mengakses pengetahuan
makanan. Mereka dapat menyampaikan kebutuhan melalui satu ruang chat,
menggunakan teks, mengirim gambar, atau berbicara melalui Voice Mode.

Aplikasi juga menyediakan riwayat pemindaian. Food Journal dan Nutrition
Summary tersedia sebagai kemampuan tambahan yang dapat digunakan secara
sukarela. Personalisasi diterapkan secara bertahap atau *progressive
profiling*, sehingga pengguna dapat langsung menggunakan fitur inti
tanpa harus mengisi formulir profil yang panjang.

Website menjadi platform pendukung untuk menyediakan materi edukasi,
artikel, sumber pengetahuan, serta rekap pembelajaran pengguna.

## 1.1 Rumusan konsep produk

**SEPORSEE adalah aplikasi mobile untuk mengestimasi kandungan gizi
makanan melalui pemindaian cerdas dan Asisten AI yang menggunakan basis
data nutrisi serta pedoman terkurasi. Pengguna dapat berinteraksi
melalui teks, gambar, dan suara.**

## 1.2 Nilai utama produk

-   Mempermudah pengguna mengenali makanan melalui kamera.
-   Mengubah hasil pengenalan makanan menjadi informasi gizi yang lebih
    mudah dipahami.
-   Menghubungkan informasi nutrisi dengan sumber data yang dapat
    ditelusuri.
-   Menyediakan satu asisten AI untuk pertanyaan dan eksplorasi terkait
    pangan.
-   Menyesuaikan penjelasan berdasarkan preferensi dan konteks pengguna.
-   Mengurangi kebutuhan pengguna untuk mencari informasi dari banyak
    sumber secara terpisah.

------------------------------------------------------------------------

# 2. Identitas dan Arah Produk

## 2.1 Identitas Brand SEPORSEE

  ---------------------------------------------------------------------
  Elemen                             Keputusan / Status
  ---------------------------------- ----------------------------------
  Nama brand                         **SEPORSEE**

  Nama aplikasi                      SEPORSEE

  Nama AI Assistant                  Belum ditentukan

  Judul produk dari tim              SEPORSEE: Estimasi Kandungan Gizi
                                     Makanan Berbasis Pemindai Cerdas
                                     dan Asisten AI Berlandaskan
                                     Pedoman Terkurasi Terintegrasi
                                     Mobile

  Judul produk yang direkomendasikan **SEPORSEE: Aplikasi Mobile untuk
                                     Estimasi Kandungan Gizi Makanan
                                     melalui Pemindaian Cerdas dan
                                     Asisten AI Berbasis Pedoman
                                     Terkurasi**

  Deskripsi produk                   AI-Powered Food Scanner &
                                     Nutrition Assistant

  Tagline                            Belum ditetapkan

  Logo                               Belum ditentukan

  Warna utama                        Belum ditentukan

  Tipografi                          Belum ditentukan

  Gaya ilustrasi                     Belum ditentukan

  Domain website                     Belum ditentukan

  Model bisnis                       Perlu riset dan validasi
  ---------------------------------------------------------------------

Nama **SEPORSEE** diperlakukan sebagai nama brand final berdasarkan
keputusan tim. Dokumen ini tidak menetapkan kepanjangan, singkatan, atau
filosofi resmi nama tersebut karena makna nama perlu dikonfirmasi
langsung oleh tim pendiri.

### 2.1.1 Rumusan judul produk

Judul dari tim tetap dipertahankan sebagai rumusan awal:

> **SEPORSEE: ESTIMASI KANDUNGAN GIZI MAKANAN BERBASIS PEMINDAI CERDAS
> DAN ASISTEN AI BERLANDASKAN PEDOMAN TERKURASI TERINTEGRASI MOBILE**

Untuk kebutuhan dokumen produk, proposal, dan presentasi, rumusan yang
lebih ringkas dan mudah dipahami adalah:

> **SEPORSEE: Aplikasi Mobile untuk Estimasi Kandungan Gizi Makanan
> melalui Pemindaian Cerdas dan Asisten AI Berbasis Pedoman Terkurasi**

Perubahan ini mempertahankan empat unsur inti: 1. Estimasi kandungan
gizi makanan. 2. Pemindaian cerdas sebagai pintu masuk utama. 3. Asisten
AI sebagai sarana interaksi dan edukasi. 4. Pedoman terkurasi sebagai
landasan pengetahuan.

Frasa "aplikasi mobile" menjelaskan bentuk produk secara langsung. Frasa
"berbasis pedoman terkurasi" menjelaskan bahwa jawaban AI tidak hanya
mengandalkan pengetahuan bawaan model, tetapi juga menggunakan sumber
yang dipilih, diperiksa, dan dikelola.

### 2.1.2 Deskripsi singkat brand

**SEPORSEE** merupakan platform edukasi pangan dan gizi yang
menghubungkan pemindaian makanan, estimasi kandungan nutrisi, dan
Asisten AI dalam satu aplikasi mobile. SEPORSEE membantu pengguna
mengenali makanan, memeriksa perkiraan komposisi gizinya, memahami
informasi tersebut, dan mengeksplorasi pertanyaan lanjutan dengan
dukungan data serta referensi yang dapat ditelusuri.

### 2.1.3 Usulan tagline, belum final

Pilihan awal: - **Kenali Makananmu, Pahami Gizimu.** --- rekomendasi
utama. - Pindai Makanan, Pahami Kandungannya. - Satu Pindai, Lebih Paham
Gizi.

Tagline final perlu diuji agar mudah diingat, tidak terlalu teknis, dan
sesuai dengan karakter brand.

### 2.1.4 Janji utama brand

SEPORSEE berkomitmen membantu pengguna memahami makanan melalui
informasi yang: - Lebih mudah diakses. - Berbasis data komposisi
pangan. - Didukung pedoman dan sumber terkurasi. - Menjelaskan estimasi
dan keterbatasannya. - Dapat dipersonalisasi sesuai preferensi
pengguna. - Tidak menggantikan penilaian tenaga kesehatan.

### 2.1.5 Karakter komunikasi brand

Karakter komunikasi yang direkomendasikan: - **Mudah dipahami:**
menggunakan bahasa sederhana tanpa menghilangkan ketepatan informasi. -
**Terpercaya:** menyertakan sumber dan menjelaskan dasar estimasi. -
**Tidak menghakimi:** tidak mempermalukan atau menyalahkan pilihan
makanan pengguna. - **Edukatif:** menjelaskan alasan, bukan hanya
memberikan kesimpulan. - **Transparan:** mengakui jika data atau
identifikasi belum cukup. - **Inklusif:** mempertimbangkan variasi
makanan, budaya, preferensi, dan kebutuhan aksesibilitas.

Warna, tipografi, logo, dan gaya visual belum dikunci. Identitas visual
akan ditentukan setelah positioning dan kebutuhan pengguna tervalidasi.

## 2.2 Visi produk

Menjadi platform digital yang memudahkan masyarakat memahami makanan dan
gizi melalui teknologi pengenalan makanan, kecerdasan buatan, serta
pengetahuan yang bersumber dari data tepercaya.

## 2.3 Misi produk

1.  Mengembangkan pemindaian makanan yang mudah digunakan.
2.  Menyediakan informasi komposisi pangan dengan sumber yang jelas.
3.  Membantu pengguna memahami fungsi zat gizi melalui penjelasan
    sederhana.
4.  Menghadirkan asisten AI yang mampu menjawab pertanyaan pangan
    berdasarkan sumber terverifikasi.
5.  Menyediakan pengalaman belajar yang personal, interaktif, dan dapat
    diakses melalui teks maupun suara.
6.  Mendorong literasi pangan dan gizi tanpa menggantikan konsultasi
    tenaga kesehatan.

## 2.4 Positioning

**SEPORSEE** diposisikan sebagai **AI-powered food recognition and
nutrition education platform**.

Produk bukan: - Aplikasi diagnosis penyakit. - Pengganti dokter, ahli
gizi, atau tenaga kesehatan. - Alat laboratorium untuk mengukur
kandungan makanan. - Sistem yang dapat memastikan seluruh bahan makanan
hanya melalui foto. - Aplikasi penghitung kalori yang menjanjikan angka
pasti dari satu foto.

------------------------------------------------------------------------

# 3. Masalah Pengguna dan Peluang Produk

Bagian ini merupakan hipotesis masalah yang harus diuji melalui riset
pengguna. Jangan menganggap semua masalah berikut sudah terbukti dialami
seluruh calon pengguna.

## 3.1 Hipotesis masalah

1.  Pengguna sering tidak mengetahui komposisi zat gizi makanan yang
    dikonsumsi.
2.  Informasi kandungan gizi tersebar di berbagai sumber dan tidak
    selalu mudah dipahami.
3.  Pengguna sulit membedakan kandungan gizi makanan berdasarkan bahan
    dan metode pengolahan.
4.  Pengguna membutuhkan cara yang lebih praktis untuk mencari informasi
    makanan.
5.  Informasi gizi yang ditemukan di internet dapat berbeda kualitas dan
    konteksnya.
6.  Pengguna membutuhkan penjelasan yang sesuai dengan tingkat
    pengetahuan dan preferensi masing-masing.

## 3.2 Peluang solusi

Aplikasi menggabungkan kamera, basis data komposisi pangan, AI
Assistant, dan sistem edukasi dalam satu pengalaman.

Contoh alur nilai: - Pengguna memotret makanan. - Aplikasi
mengidentifikasi kandidat makanan. - Pengguna mengonfirmasi jenis,
komponen, dan porsi. - Sistem mengambil data komposisi pangan. -
Aplikasi menyajikan estimasi kandungan gizi. - AI menjelaskan arti
kandungan tersebut. - Pengguna dapat bertanya lebih lanjut atau
menyimpan hasil.

## 3.3 Segmen pengguna yang perlu divalidasi

Segmen berikut masih berupa hipotesis untuk riset pasar:

-   Masyarakat umum yang ingin memahami kandungan makanan.
-   Mahasiswa dan pelajar yang mempelajari literasi pangan dan gizi.
-   Pengguna yang ingin membangun kebiasaan makan lebih sadar.
-   Keluarga yang ingin memahami komposisi makanan sehari-hari.
-   Pengguna yang memiliki preferensi atau pembatasan makanan.
-   Institusi pendidikan atau komunitas yang membutuhkan media edukasi
    pangan.

Target usia, segmen prioritas, kemampuan membayar, dan kebutuhan khusus
harus ditentukan melalui wawancara, survei, dan uji prototipe.

------------------------------------------------------------------------

# 4. Prinsip Dasar Pengembangan Produk

Prinsip berikut menjadi pedoman untuk seluruh keputusan desain dan
teknologi.

## 4.1 Data lebih penting daripada tebakan AI

AI boleh membantu mengenali makanan dan menjelaskan informasi. Namun,
angka kandungan gizi harus berasal dari basis data komposisi pangan,
label produk yang terbaca, atau perhitungan resep yang dapat dijelaskan.

AI tidak boleh mengarang angka nutrisi ketika data tidak tersedia.

## 4.2 Foto tidak otomatis menunjukkan porsi

Foto dapat membantu mengenali jenis makanan dan komponen yang terlihat.
Foto tunggal tidak selalu cukup untuk mengetahui berat makanan, bahan
tersembunyi, minyak yang terserap, gula, garam, saus, atau resep yang
digunakan.

Aplikasi harus meminta konfirmasi porsi atau menampilkan estimasi dengan
tingkat ketidakpastian yang jelas.

## 4.3 Pengguna harus dapat mengoreksi hasil AI

Sistem harus menyediakan pilihan untuk: - Mengganti nama makanan. -
Menghapus komponen yang salah. - Menambahkan komponen yang terlewat. -
Mengubah metode pengolahan. - Mengubah ukuran porsi. - Menandai hasil
sebagai tidak sesuai.

## 4.4 Sumber informasi harus dapat ditelusuri

Informasi nutrisi dan edukasi sebaiknya menampilkan: - Nama sumber. -
Penerbit. - Tahun atau versi. - Tanggal pembaruan jika tersedia. -
Tautan sumber. - Keterangan apakah data berasal dari pengukuran,
perhitungan, label, atau estimasi.

## 4.5 Personalisasi harus relevan dan proporsional

Profil pengguna dikumpulkan secara bertahap. Aplikasi hanya meminta data
yang dibutuhkan oleh fitur yang sedang digunakan.

## 4.6 Keselamatan lebih penting daripada kelengkapan fitur

Informasi alergi, intoleransi, keamanan pangan, dan klaim kesehatan
harus ditangani dengan hati-hati. Aplikasi tidak boleh menjamin makanan
aman hanya berdasarkan tampilan foto.

------------------------------------------------------------------------

# 5. Struktur Navigasi Aplikasi Android

## 5.1 Bottom navigation final

Aplikasi menggunakan lima menu utama.

  -----------------------------------------------------------------------
  No.                     Menu                    Fungsi utama
  ----------------------- ----------------------- -----------------------
  1                       Beranda                 Dashboard dan akses
                                                  cepat ke fitur inti

  2                       Asisten                 Satu ruang percakapan
                                                  AI untuk seluruh
                                                  kebutuhan edukasi dan
                                                  eksplorasi

  3                       Scan                    Pemindaian makanan
                                                  melalui kamera

  4                       Riwayat                 Riwayat scan dan
                                                  catatan konsumsi
                                                  opsional

  5                       Profil                  Data dasar, alergi,
                                                  preferensi, dan
                                                  pengaturan
  -----------------------------------------------------------------------

Tombol **Scan** ditempatkan di posisi tengah dan dibuat paling menonjol
karena merupakan fitur inti produk.

## 5.2 Prinsip navigasi

-   Jangan menambahkan terlalu banyak menu utama.
-   Kemampuan AI ditempatkan dalam satu ruang percakapan.
-   Quick action hanya membantu memulai tugas, bukan membuka banyak
    halaman terpisah.
-   Hasil analisis dapat dibuka kembali melalui Riwayat.
-   Profil tidak wajib lengkap saat pendaftaran.
-   Food Journal dan Nutrition Summary tidak boleh mengganggu pengguna
    yang hanya ingin memindai makanan.

------------------------------------------------------------------------

# 6. Spesifikasi Menu Beranda

Beranda merupakan pusat akses cepat. Beranda harus mengarahkan pengguna
ke pemindaian makanan dan interaksi AI, bukan menjadi dashboard yang
penuh angka.

## 6.1 Komponen beranda

### A. Header pengguna

-   Sapaan berdasarkan waktu atau nama panggilan jika tersedia.
-   Akses singkat ke profil.
-   Indikator status akun bila diperlukan.

### B. Primary Scan Card

Komponen paling menonjol pada beranda.

Isi: - Ajakan untuk memindai makanan. - Tombol "Scan Food". - Akses
kamera. - Akses galeri.

### C. Ask AI Shortcut

Kolom atau kartu singkat untuk memulai percakapan.

Contoh placeholder: - "Tanyakan sesuatu tentang makanan dan gizi..." -
"Apa yang ingin kamu ketahui hari ini?"

Ketika ditekan, pengguna diarahkan ke ruang Asisten dengan pertanyaan
yang dapat langsung diketik.

### D. Quick Actions

Tampilkan beberapa pintasan yang paling relevan: - Bandingkan makanan. -
Susun menu. - Pelajari zat gizi. - Pahami label makanan.

Jumlah pintasan dapat disesuaikan berdasarkan hasil pengujian. Jangan
menampilkan seluruh kemampuan AI sekaligus.

### E. Recent Scans

Menampilkan beberapa hasil scan terbaru.

Setiap item berisi: - Thumbnail makanan. - Nama makanan. - Waktu
pemindaian. - Ringkasan singkat. - Akses ke hasil analisis.

Tautan "Lihat Semua" mengarah ke Riwayat dengan filter Scan aktif.

### F. Personalized Insight

Insight hanya ditampilkan jika data yang mendukung tersedia.

Contoh: - Materi edukasi yang relevan dengan pertanyaan terakhir. -
Penjelasan lanjutan dari makanan yang baru dipindai. - Rekomendasi
materi berdasarkan minat belajar.

Jangan menampilkan klaim pola konsumsi jika pengguna belum mengaktifkan
Food Journal atau datanya belum memadai.

### G. Food Journal Snapshot

Komponen ini hanya muncul apabila pengguna mengaktifkan Food Journal.

Isi dapat berupa: - Jumlah catatan hari ini. - Waktu makan yang sudah
dicatat. - Pintasan untuk menambah catatan. - Ringkasan nutrisi yang
tersedia.

Jika Food Journal belum diaktifkan, beranda tidak perlu menampilkan
kartu kosong atau pesan yang memaksa pengguna mengaktifkannya.

## 6.2 Urutan prioritas visual beranda

1.  Tombol Scan Food.
2.  Ask AI.
3.  Recent Scans.
4.  Quick Actions.
5.  Personalized Learning Insight.
6.  Food Journal Snapshot jika aktif.

------------------------------------------------------------------------

# 7. Spesifikasi Menu Asisten

## 7.1 Konsep utama

Asisten merupakan **satu ruang chat terpadu** yang menangani berbagai
kemampuan AI.

Pengguna tidak perlu membuka Food Library, Nutrient Explorer, Food
Comparison, atau Balanced Plate sebagai menu terpisah. Pengguna cukup
bertanya melalui percakapan.

Asisten dapat menerima: - Pesan teks. - Foto makanan. - Foto label
pangan. - Pertanyaan berdasarkan hasil scan. - Perintah suara melalui
Voice Mode. - Permintaan untuk menyimpan catatan ke Food Journal jika
fitur tersebut aktif.

## 7.2 Tampilan awal Asisten

Komponen yang direkomendasikan:

1.  Header nama asisten dan status.
2.  Tombol percakapan baru.
3.  Akses daftar percakapan sebelumnya.
4.  Sapaan dan penjelasan singkat kemampuan AI.
5.  Quick action chips.
6.  Kolom chat.
7.  Tombol lampiran.
8.  Tombol kamera atau galeri.
9.  Tombol mikrofon.
10. Tombol kirim.

Nama asisten dan identitas visual belum ditentukan.

## 7.3 Quick action chips

Quick action membantu pengguna memulai tugas tertentu. Chip tidak perlu
membuka halaman khusus. Chip cukup mengirim instruksi awal atau
mengaktifkan konteks percakapan.

  Quick action    Perilaku
  --------------- --------------------------------------------------
  Bandingkan      Memulai alur perbandingan dua atau lebih makanan
  Susun Menu      Memulai percakapan penyusunan menu
  Analisis Foto   Membuka kamera atau galeri
  Belajar Gizi    Memulai eksplorasi zat gizi
  Pahami Label    Meminta pengguna mengunggah foto label pangan

Chip dapat berubah secara kontekstual.

Contoh: setelah pengguna memindai ayam goreng, sistem dapat
menawarkan: - Bandingkan dengan ayam rebus. - Pelajari kandungan
protein. - Jelaskan pengaruh penggorengan. - Tanyakan hasil scan.

## 7.4 Kemampuan utama AI Assistant

### A. Food Knowledge

Pengguna dapat menanyakan: - Kandungan gizi makanan. - Bahan utama. -
Perbedaan makanan. - Variasi metode pengolahan. - Sumber zat gizi. -
Fungsi zat gizi dalam tubuh. - Pengetahuan makanan tradisional
Indonesia.

Contoh: - "Apa kandungan gizi tempe?" - "Apa perbedaan nasi putih dan
nasi merah?" - "Bagaimana proses fermentasi memengaruhi tempe?"

Jawaban harus menggunakan data komposisi pangan dan sumber edukasi yang
relevan.

### B. Food Comparison

Pengguna dapat membandingkan: - Dua makanan. - Beberapa sumber
protein. - Makanan dengan metode pengolahan berbeda. - Produk pangan
berdasarkan label. - Makanan berdasarkan ukuran porsi.

Contoh: - "Bandingkan tempe dan tahu berdasarkan protein." - "Apa
perbedaan telur rebus dan telur goreng?" - "Bandingkan dua produk ini
berdasarkan gula dan natrium."

Hasil perbandingan sebaiknya ditampilkan sebagai kartu atau tabel
visual, bukan hanya paragraf.

Data perbandingan harus menggunakan: - Porsi yang setara. - Kondisi
pengolahan yang jelas. - Sumber data yang sebanding. - Satuan yang
konsisten.

Jika dua data berasal dari kondisi atau sumber berbeda, sistem harus
menyebutkan keterbatasannya.

### C. Meal Assistant

Pengguna dapat meminta: - Contoh menu makan. - Alternatif bahan
makanan. - Variasi sumber protein. - Ide menu berdasarkan preferensi. -
Susunan makanan dengan prinsip gizi seimbang. - Alternatif makanan yang
menghindari bahan tertentu.

Contoh: - "Buatkan contoh menu makan siang tanpa seafood." - "Apa
alternatif lauk nabati selain tempe?" - "Bantu susun piring makan dengan
nasi, ikan, sayur, dan buah."

Rekomendasi harus bersifat edukatif dan tidak menjanjikan terapi
penyakit.

### D. Nutrition Education

Pengguna dapat mempelajari: - Karbohidrat. - Protein. - Lemak. -
Serat. - Vitamin. - Mineral. - Air. - Label gizi. - Porsi makanan. -
Pedoman gizi seimbang. - Pengaruh metode pengolahan makanan.

Jawaban dapat disesuaikan dengan tingkat pemahaman pengguna.

### E. Food Label Understanding

Pengguna mengirim foto label pangan. Sistem: 1. Membaca teks label
menggunakan OCR. 2. Mengidentifikasi informasi nilai gizi. 3.
Menampilkan hasil ekstraksi untuk dikonfirmasi. 4. Menjelaskan energi,
gula, lemak, protein, natrium, dan komponen lain yang tercantum. 5.
Menjelaskan ukuran saji dan jumlah sajian per kemasan. 6. Menyertakan
sumber pedoman yang relevan.

OCR tidak boleh dianggap selalu benar. Pengguna perlu dapat mengoreksi
hasil pembacaan.

### F. Scan Follow-up

Pengguna dapat melanjutkan diskusi dari hasil pemindaian.

Contoh: - "Mengapa kandungan lemaknya cukup tinggi?" - "Apa fungsi
protein dalam makanan ini?" - "Bandingkan dengan versi yang direbus." -
"Apa alternatif makanan dengan komposisi serupa?"

Konteks hasil scan dapat diteruskan ke Asisten melalui tombol "Tanya AI
tentang makanan ini".

## 7.5 Tampilan hasil percakapan

Asisten tidak boleh hanya menghasilkan teks panjang.

Jenis respons yang direkomendasikan: - Paragraf penjelasan. - Tabel
perbandingan. - Kartu makanan. - Kartu zat gizi. - Kartu referensi. -
Grafik sederhana jika data memadai. - Kartu susunan menu. - Kartu
peringatan alergi. - Kartu sumber informasi.

Setiap komponen visual harus dapat dibuka untuk melihat detail.

## 7.6 Sumber dan transparansi jawaban

Jawaban yang menggunakan RAG sebaiknya menampilkan bagian "Sumber
Informasi".

Informasi sumber dapat berisi: - Judul dokumen. - Lembaga penerbit. -
Tahun atau versi. - Halaman atau bagian dokumen jika tersedia. - Tautan
sumber.

Jika sistem tidak menemukan sumber yang cukup, AI harus menyatakan
keterbatasan tersebut.

## 7.7 Manajemen percakapan

Fitur yang direkomendasikan: - Percakapan baru. - Daftar percakapan
sebelumnya. - Mengganti judul percakapan. - Menghapus percakapan. -
Melanjutkan percakapan. - Mengirim ulang pesan jika gagal. - Menyalin
jawaban. - Membagikan hasil jika pengguna menghendaki.

Riwayat chat berbeda dari Scan History. Riwayat chat menyimpan diskusi,
sedangkan Scan History menyimpan hasil pemindaian.

------------------------------------------------------------------------

# 8. Voice Mode

## 8.1 Keputusan produk

Voice Mode tersedia sebagai kemampuan opsional di dalam AI Assistant.

Versi awal menggunakan komunikasi bergiliran: 1. Pengguna menekan
mikrofon. 2. Pengguna berbicara. 3. Sistem mengubah audio menjadi teks.
4. AI memproses pertanyaan. 5. AI menghasilkan jawaban. 6. Sistem
membacakan jawaban. 7. Pengguna dapat melanjutkan dengan giliran
berikutnya.

Pengembangan real-time dengan streaming recognition dan kemampuan
menyela jawaban menjadi rencana lanjutan.

## 8.2 Tampilan Voice Mode

Komponen: - Indikator Listening. - Animasi gelombang suara. - Transkrip
ucapan. - Indikator Thinking. - Indikator Speaking. - Tombol hentikan
atau keluar. - Tombol mute jika diperlukan.

Status antarmuka: - Idle. - Listening. - Transcribing. - Processing. -
Speaking. - Error. - Completed.

## 8.3 Teknologi suara

  ---------------------------------------------------------------------
  Kebutuhan                          Kandidat teknologi
  ---------------------------------- ----------------------------------
  Speech-to-Text                     DeepSeek ASR

  Text-to-Speech                     DeepSeek TTS

  Alternatif STT                     Android SpeechRecognizer atau
                                     layanan streaming yang sesuai

  Alternatif TTS                     Android TextToSpeech

  Real-time lanjutan                 Streaming STT dan TTS melalui
                                     arsitektur audio khusus
  ---------------------------------------------------------------------

Catatan teknis berdasarkan dokumentasi DeepSeek: - ASR menerima file
audio dan mengembalikan transkrip lengkap. - ASR DeepSeek yang
terdokumentasi belum menyediakan streaming recognition. - TTS mendukung
output audio dan streaming melalui WebSocket. - DeepSeek mendukung
bahasa Indonesia pada ASR dan TTS.

Karena itu, versi awal bergiliran lebih realistis. Pengalaman real-time
membutuhkan komponen streaming tambahan.

## 8.4 Kontrol dan privasi suara

-   Mikrofon hanya aktif setelah pengguna memberikan tindakan eksplisit.
-   Tampilkan indikator saat aplikasi merekam.
-   Sediakan tombol berhenti.
-   Jangan menyimpan audio secara permanen tanpa kebutuhan dan
    persetujuan.
-   Sediakan pilihan menggunakan chat teks.
-   Beri informasi ketika layanan suara membutuhkan koneksi internet.

------------------------------------------------------------------------

# 9. Spesifikasi Menu Scan

## 9.1 Tujuan

Scan merupakan fitur inti yang mengenali makanan melalui kamera dan
menghubungkan hasil pengenalan dengan data komposisi pangan.

## 9.2 Mode pemindaian

### A. Food Scanner

Mode utama untuk memindai makanan siap konsumsi atau makanan yang
disajikan.

### B. Packaged Food Scanner

Mode tambahan untuk membaca label pangan kemasan.

### C. Barcode Scanner

Mode tambahan untuk membaca kode produk dan mencari kecocokan pada
katalog produk.

Food Scanner tetap menjadi mode utama. Dua mode tambahan tidak boleh
membuat halaman kamera terlalu rumit.

## 9.3 Alur Food Scanner

1.  Pengguna membuka Scan.
2.  Aplikasi menampilkan kamera.
3.  Pengguna memotret makanan atau memilih gambar dari galeri.
4.  Sistem memeriksa kualitas gambar.
5.  Model vision mengenali kandidat makanan.
6.  Sistem menampilkan kandidat dan komponen yang terdeteksi.
7.  Pengguna mengonfirmasi atau mengoreksi identifikasi.
8.  Pengguna menentukan porsi atau ukuran sajian.
9.  Pengguna mengonfirmasi metode pengolahan jika relevan.
10. Backend mencocokkan makanan dengan database nutrisi.
11. Sistem menghitung estimasi kandungan gizi.
12. Hasil analisis ditampilkan.
13. Pengguna dapat menyimpan hasil atau melanjutkan ke AI Assistant.

## 9.4 Konfirmasi identifikasi

Jangan langsung menganggap hasil model benar.

Tampilan konfirmasi dapat berisi: - Nama makanan utama. - Komponen
makanan. - Kandidat alternatif. - Metode pengolahan. - Tingkat keyakinan
model jika tersedia. - Tombol koreksi.

Untuk makanan campuran, sistem harus dapat memisahkan komponen yang
terlihat apabila model mampu melakukannya.

Contoh: - Nasi. - Ayam goreng. - Tumis sayur. - Sambal.

Jika sistem tidak dapat mengenali makanan, tampilkan pilihan untuk
mengambil ulang foto atau memasukkan nama makanan secara manual.

## 9.5 Estimasi porsi

Estimasi porsi merupakan salah satu sumber ketidakpastian terbesar.

Pilihan input: - Gram jika pengguna mengetahui beratnya. - Porsi kecil,
sedang, atau besar. - Ukuran rumah tangga. - Jumlah potong atau unit. -
Pilihan porsi berdasarkan referensi visual yang telah divalidasi.

Jangan menampilkan estimasi gram seolah merupakan pengukuran pasti dari
foto.

Jika porsi tidak dapat diperkirakan dengan baik, tampilkan rentang atau
minta pengguna mengonfirmasi.

## 9.6 Halaman hasil scan

Komponen hasil: 1. Foto makanan. 2. Nama makanan yang telah
dikonfirmasi. 3. Komponen makanan. 4. Porsi yang digunakan dalam
perhitungan. 5. Metode pengolahan. 6. Estimasi energi. 7. Protein. 8.
Karbohidrat. 9. Lemak. 10. Serat dan mikronutrien jika datanya tersedia.
11. Penjelasan singkat. 12. Sumber data. 13. Tingkat ketidakpastian. 14.
Tombol "Tanya AI". 15. Tombol simpan ke Riwayat. 16. Tombol tambah ke
Food Journal jika aktif.

## 9.7 Aturan estimasi nutrisi

-   Nilai nutrisi harus dihitung dari data terstruktur.
-   Simpan basis perhitungan, misalnya per 100 gram atau per porsi.
-   Pastikan kondisi mentah, matang, dan metode pengolahan sesuai.
-   Hindari menggunakan data makanan yang hanya memiliki nama mirip.
-   Jika resep makanan campuran tidak diketahui, tampilkan estimasi dan
    keterbatasan.
-   Jangan menyimpulkan kandungan minyak, gula, garam, atau bahan
    tersembunyi hanya dari foto.
-   Jangan memberikan angka yang tidak didukung sumber.

## 9.8 Packaged Food Scanner

Alur: 1. Pengguna memotret label. 2. OCR mengekstrak teks. 3. Sistem
mengidentifikasi nama produk dan tabel nilai gizi. 4. Pengguna
mengonfirmasi hasil OCR. 5. Sistem menampilkan informasi per sajian dan
per kemasan jika tersedia. 6. AI menjelaskan informasi label.

## 9.9 Barcode Scanner

Barcode hanya memberikan identitas atau kode produk. Barcode tidak
otomatis memberikan kandungan gizi.

Setelah kode terbaca, sistem harus: 1. Mencari kode pada katalog produk.
2. Memeriksa apakah produk ditemukan. 3. Mengambil data label atau
sumber produk yang sesuai. 4. Menampilkan kecocokan dan tanggal
pembaruan. 5. Meminta foto label apabila produk tidak ditemukan atau
data tidak lengkap.

------------------------------------------------------------------------

# 10. Spesifikasi Menu Riwayat

## 10.1 Konsep

Riwayat menjadi pusat penyimpanan aktivitas pengguna yang berhubungan
dengan makanan.

Struktur yang direkomendasikan adalah satu halaman aktivitas dengan
filter yang jelas: - Semua. - Scan. - Jurnal.

Setiap item harus memiliki label tipe aktivitas. Jangan menyamakan
pemindaian dengan konsumsi.

## 10.2 Riwayat Scan

Fitur utama dan aktif secara default.

Informasi: - Foto. - Nama makanan. - Waktu pemindaian. - Ringkasan
hasil. - Status identifikasi. - Akses ke hasil lengkap.

Aksi: - Buka hasil. - Edit identifikasi jika fitur koreksi disediakan. -
Hapus. - Cari. - Filter tanggal. - Tanya AI berdasarkan hasil scan. -
Tambahkan ke Food Journal.

## 10.3 Food Journal

Food Journal bersifat opsional dan dapat diaktifkan pengguna.

Tujuan: Mencatat makanan yang benar-benar dikonsumsi, bukan sekadar
makanan yang pernah dipindai.

Sumber input: - Impor dari hasil scan. - Input manual. - Input melalui
percakapan AI. - Voice Food Logging.

Data setiap catatan: - Nama makanan. - Komponen. - Porsi. - Tanggal dan
waktu. - Kategori makan: sarapan, makan siang, makan malam, atau
camilan. - Metode pengolahan. - Catatan tambahan.

Pengguna dapat: - Menambah catatan. - Mengedit catatan. - Menghapus
catatan. - Mengubah porsi. - Mengubah waktu makan. - Melihat ringkasan.

## 10.4 Nutrition Summary

Nutrition Summary berada di dalam Food Journal, bukan menu utama yang
terpisah.

Isi: - Ringkasan harian. - Ringkasan mingguan. - Estimasi energi dari
catatan. - Protein, karbohidrat, dan lemak. - Serat dan zat gizi lain
jika tersedia. - Ringkasan kelompok makanan. - Insight edukatif.

Aturan: - Summary hanya menghitung catatan yang dimasukkan. - Sistem
tidak boleh menganggap catatan lengkap jika pengguna belum mencatat
semua makanan. - Jangan menyatakan pengguna kekurangan atau kelebihan
zat gizi hanya berdasarkan data parsial. - Pembandingan dengan kebutuhan
harian memerlukan data profil dan metode perhitungan yang tervalidasi. -
Nutrition Summary tidak wajib muncul jika Food Journal belum diaktifkan.

## 10.5 Hubungan Riwayat dengan Beranda

Beranda menampilkan: - Beberapa scan terbaru. - Tombol menuju seluruh
riwayat. - Ringkasan Food Journal jika aktif. - Insight hanya
berdasarkan data yang memadai.

Dengan cara ini, Riwayat mendukung Beranda tanpa membuat Beranda penuh
dengan grafik.

------------------------------------------------------------------------

# 11. Personalisasi Pengguna: Progressive Profiling

## 11.1 Prinsip

Pengguna tidak diwajibkan mengisi seluruh profil ketika pertama kali
mendaftar.

Sistem meminta informasi ketika informasi tersebut relevan dengan fitur
yang sedang digunakan.

## 11.2 Tahap personalisasi

### Tahap 1 --- First-time setup

Informasi minimal: - Nama panggilan, opsional. - Bahasa. - Kelompok usia
jika diperlukan untuk pengalaman yang sesuai.

Pengguna dapat melewati informasi yang tidak wajib.

### Tahap 2 --- Contextual profiling

Data diminta sesuai kebutuhan: - Alergi saat menggunakan rekomendasi
makanan. - Preferensi diet saat menyusun menu. - Gaya belajar ketika
menggunakan materi edukasi. - Preferensi audio ketika mengaktifkan Voice
Mode.

### Tahap 3 --- Advanced profile

Pengguna dapat melengkapi: - Food allergies. - Food intolerances. -
Dietary preferences. - Learning preferences. - Personal learning
goals. - Accessibility preferences.

## 11.3 Kategori profil

### A. Personal Information

-   Nama panggilan.
-   Kelompok usia.
-   Bahasa.
-   Preferensi satuan.

Tanggal lahir lengkap tidak perlu diminta jika kelompok usia sudah
cukup.

### B. Food Allergies

Contoh bahan: - Susu. - Telur. - Kacang tanah. - Kacang pohon. -
Kedelai. - Gandum. - Ikan. - Krustasea. - Moluska. - Wijen. - Bahan lain
yang dapat ditambahkan pengguna.

Daftar alergen harus disusun dan divalidasi berdasarkan sumber keamanan
pangan yang relevan.

### C. Food Intolerances

Dibedakan dari alergi. Pengguna dapat menandai bahan atau komponen yang
perlu dihindari karena intoleransi.

### D. Dietary Preferences

Contoh: - Vegetarian. - Vegan. - Pescatarian. - Tidak mengonsumsi
seafood. - Mengurangi gula. - Mengurangi garam. - Preferensi lain.

### E. Learning Preferences

-   Penjelasan sederhana atau mendalam.
-   Membaca atau mendengarkan.
-   Bahasa pilihan.
-   Preferensi ukuran teks.
-   Preferensi aksesibilitas.

### F. Personal Goals

Fokus awal: - Belajar kandungan gizi. - Memahami makanan lokal. -
Memahami label pangan. - Belajar gizi seimbang. - Mengenal sumber zat
gizi.

Tujuan klinis atau pengelolaan penyakit tidak menjadi fokus awal tanpa
validasi tenaga kesehatan.

## 11.4 Penerapan profil pada AI

AI menerima konteks profil yang relevan saja.

Contoh: - Pengguna memiliki alergi kacang tanah. - Pengguna memilih
vegetarian. - Pengguna lebih menyukai penjelasan sederhana.

Ketika pengguna meminta alternatif protein, AI harus mempertimbangkan
preferensi vegetarian dan tidak merekomendasikan kacang tanah.

Namun, AI tidak boleh menyatakan makanan aman hanya karena tidak melihat
bahan alergen pada foto. Bahan tersembunyi dan kontaminasi silang tetap
mungkin terjadi.

## 11.5 Privasi profil

Informasi alergi dan intoleransi perlu diperlakukan sebagai data
sensitif atau data yang berhubungan dengan kesehatan.

Persyaratan: - Jelaskan tujuan pengumpulan data. - Minta persetujuan
yang sesuai. - Terapkan akses berbasis kebutuhan. - Lindungi data saat
disimpan dan dikirim. - Sediakan pengubahan dan penghapusan profil. -
Jangan mengirim seluruh profil ke model jika hanya sebagian konteks yang
dibutuhkan. - Hindari menyimpan informasi sensitif dalam log teknis yang
tidak diperlukan.

------------------------------------------------------------------------

# 12. Website Pendukung

Website menjadi pendamping aplikasi Android. Website bukan pengganti
pengalaman pemindaian utama.

## 12.1 Fungsi website

### A. Educational Hub

Berisi: - Artikel tentang zat gizi. - Materi makanan. - Pedoman gizi
seimbang. - Cara membaca label. - Edukasi keamanan pangan. - Informasi
sumber dan referensi.

### B. Learning Center

Berisi: - Materi pembelajaran terstruktur. - Kategori topik. - Artikel
yang dapat disimpan. - Materi yang direkomendasikan. - Kuis atau
pengetahuan singkat sebagai fitur tambahan, bukan inti aplikasi.

### C. User Learning Recap

Jika pengguna masuk menggunakan akun yang sama, website dapat
menampilkan: - Materi yang pernah dibaca. - Topik yang dipelajari. -
Materi tersimpan. - Riwayat pembelajaran. - Ringkasan aktivitas edukasi.

### D. Source and Reference Portal

Menampilkan: - Daftar sumber resmi. - Dokumen pedoman. - Referensi data
nutrisi. - Informasi pembaruan konten. - Penjelasan metodologi
informasi.

### E. Content Management

Untuk tim internal: - Mengelola materi edukasi. - Memasukkan dokumen
sumber. - Memeriksa versi regulasi. - Mengelola konten RAG. - Meninjau
koreksi informasi.

## 12.2 Hubungan aplikasi dan website

-   Akun pengguna dapat tersinkronisasi.
-   Materi yang disimpan dapat dibuka di kedua platform.
-   Rekap pembelajaran dapat dilihat melalui website.
-   Riwayat scan tetap berpusat pada aplikasi Android.
-   Website dapat menampilkan ringkasan tertentu jika pengguna
    memberikan izin.
-   Konten edukasi dan dokumen sumber dikelola secara terpusat.

------------------------------------------------------------------------

# 13. Sumber Data Nutrisi dan Pengetahuan

Bagian ini merupakan fondasi paling penting. Produk tidak boleh
mengandalkan pengetahuan model bahasa sebagai sumber angka komposisi
pangan.

## 13.1 Sumber komposisi pangan utama

### A. Tabel Komposisi Pangan Indonesia (TKPI) 2020

Penerbit: Kementerian Kesehatan Republik Indonesia.

Fungsi: - Sumber utama komposisi makanan Indonesia. - Referensi makanan
lokal. - Data zat gizi per bahan pangan. - Dasar pencocokan makanan
lokal.

TKPI menjadi prioritas untuk makanan Indonesia apabila entri dan kondisi
pangannya sesuai.

### B. USDA FoodData Central

Penerbit: United States Department of Agriculture.

Fungsi: - Melengkapi data pangan yang belum tersedia di TKPI. -
Referensi makanan internasional. - Data komposisi pangan. - Data makanan
bermerek sesuai cakupan sumber.

Jenis data FoodData Central memiliki karakteristik berbeda: - Foundation
Foods. - Experimental Foods. - Food and Nutrient Database for Dietary
Studies (FNDDS). - Branded Foods. - SR Legacy.

Sistem harus menyimpan jenis data dan sumbernya. Jangan menganggap
seluruh tipe data memiliki metode pengumpulan yang sama.

### C. Label Produk Pangan

Fungsi: - Membaca informasi nilai gizi produk kemasan. - Membandingkan
produk berdasarkan label. - Mengidentifikasi ukuran sajian dan jumlah
sajian. - Melengkapi data produk bermerek.

Data label harus diberi identitas produk, sumber foto atau dokumen, dan
tanggal pengambilan jika tersedia.

## 13.2 Hierarki pencocokan data

Urutan yang direkomendasikan: 1. Entri TKPI yang sesuai dengan nama,
bahan, dan kondisi makanan. 2. Data USDA yang sesuai jika entri lokal
tidak tersedia. 3. Data label produk yang terbaca dan terverifikasi
untuk pangan bermerek. 4. Perhitungan resep berdasarkan bahan dan berat
yang diketahui. 5. Estimasi dengan penanda ketidakpastian jika data
masih terbatas.

Jika tidak ada data yang layak, sistem harus menyatakan bahwa estimasi
belum tersedia.

## 13.3 Normalisasi data

Setiap data makanan idealnya memiliki: - Nama asli. - Nama umum. - Nama
lokal atau sinonim. - Kategori. - Bahan utama. - Metode pengolahan. -
Kondisi mentah atau matang. - Bagian yang dapat dimakan. - Basis
berat. - Satuan. - Komponen nutrisi. - Sumber. - Tahun atau versi. - ID
sumber.

Nilai nutrisi tidak boleh dicampur tanpa memastikan basis perhitungan
sama.

## 13.4 Nutrisi yang diprioritaskan

Makronutrien: - Energi. - Protein. - Karbohidrat. - Lemak. - Serat.

Mikronutrien jika tersedia: - Vitamin. - Mineral. - Natrium. - Kalium. -
Kalsium. - Zat besi. - Komponen lain sesuai sumber.

Jangan memaksakan seluruh nutrisi muncul jika data tidak tersedia.

------------------------------------------------------------------------

# 14. Knowledge Base dan RAG

## 14.1 Fungsi RAG

Retrieval-Augmented Generation (RAG) digunakan untuk memberikan konteks
pengetahuan kepada AI Assistant berdasarkan dokumen dan referensi yang
telah dikurasi.

RAG digunakan untuk: - Menjelaskan fungsi zat gizi. - Menjelaskan
pedoman gizi. - Menjawab pertanyaan edukasi pangan. - Menjelaskan
regulasi pangan. - Menjelaskan informasi label. - Menjawab FAQ. -
Menampilkan referensi jawaban.

RAG bukan pengganti database nutrisi terstruktur.

## 14.2 Pembagian knowledge collection

  Collection                    Isi
  ----------------------------- ------------------------------------------------
  `nutrition_fundamentals`      Dasar ilmu gizi
  `macronutrients`              Karbohidrat, protein, lemak, serat
  `micronutrients`              Vitamin dan mineral
  `food_composition_guide`      Panduan membaca komposisi pangan
  `indonesian_food_knowledge`   Pengetahuan makanan Indonesia
  `food_processing`             Pengolahan dan perubahan karakteristik makanan
  `balanced_nutrition`          Gizi seimbang dan Isi Piringku
  `food_labeling`               Label dan informasi nilai gizi
  `food_safety`                 Keamanan pangan
  `food_allergen_knowledge`     Alergen dan keterbatasan identifikasi
  `food_regulations`            Peraturan terkait pangan dan label
  `nutrition_faq`               Pertanyaan umum

## 14.3 Metadata dokumen

Setiap dokumen perlu memiliki metadata: - `document_id` - `title` -
`publisher` - `author` - `publication_year` - `document_version` -
`document_type` - `topic` - `category` - `page_number` - `section` -
`source_url` - `effective_date` jika dokumen hukum - `status` seperti
berlaku, diubah, dicabut, atau perlu verifikasi - `last_reviewed_at`

## 14.4 Alur RAG

1.  Pengguna mengirim pertanyaan.
2.  Backend mengidentifikasi maksud pertanyaan.
3.  Sistem menentukan apakah pertanyaan membutuhkan data numerik,
    dokumen edukasi, regulasi, atau kombinasi.
4.  Sistem mengambil data dari database terstruktur dan/atau vector
    search.
5.  Hasil retrieval diperiksa relevansi dan sumbernya.
6.  Konteks profil yang relevan ditambahkan dengan prinsip minimisasi
    data.
7.  DeepSeek menyusun jawaban berdasarkan konteks.
8.  Backend memvalidasi struktur dan referensi.
9.  Aplikasi menampilkan jawaban beserta sumber.

## 14.5 Aturan RAG

-   Dokumen hukum harus menggunakan versi yang berlaku atau menampilkan
    statusnya.
-   Dokumen yang dicabut tidak boleh digunakan sebagai dasar aturan
    terkini tanpa penjelasan historis.
-   Jawaban harus membedakan fakta sumber, estimasi, dan penjelasan AI.
-   Jika retrieval tidak menemukan bukti yang memadai, AI harus
    menyatakan keterbatasan.
-   RAG tidak boleh menjadi alasan untuk membuat klaim medis tanpa
    sumber.
-   Setiap perubahan dokumen harus memiliki versi dan tanggal pembaruan.

------------------------------------------------------------------------

# 15. Sumber Pedoman dan Regulasi

AI Assistant dapat menjelaskan pedoman dan regulasi yang berhubungan
dengan pangan, gizi, keamanan pangan, dan label pangan.

Sumber awal yang direkomendasikan:

## 15.1 Pedoman dan pengetahuan gizi

1.  **Kementerian Kesehatan RI --- Isi Piringku**
    -   Digunakan untuk edukasi komposisi makanan seimbang.
    -   Menjelaskan pembagian kelompok makanan dalam satu piring.
    -   Menjadi landasan edukasi Balanced Plate atau Meal Assistant.
2.  **Kementerian Kesehatan RI --- TKPI 2020**
    -   Digunakan sebagai sumber komposisi pangan Indonesia.
3.  **World Health Organization --- Healthy Diet**
    -   Digunakan sebagai referensi edukasi pola makan sehat.
    -   Informasi perlu disesuaikan dengan konteks usia dan pedoman
        nasional.
4.  **Angka Kecukupan Gizi Indonesia**
    -   Dapat menjadi referensi lanjutan untuk pengembangan kebutuhan
        gizi berdasarkan kelompok umur dan karakteristik pengguna.
    -   Penerapan perhitungan kebutuhan individu harus ditinjau oleh
        ahli gizi dan menggunakan dasar regulasi yang berlaku.

## 15.2 Regulasi pangan Indonesia

Sumber awal yang perlu dimasukkan dan diverifikasi secara berkala:

1.  **Undang-Undang Nomor 18 Tahun 2012 tentang Pangan**, sebagaimana
    telah mengalami perubahan.
2.  **Peraturan Pemerintah Nomor 86 Tahun 2019 tentang Keamanan
    Pangan**, sebagaimana diubah dengan **PP Nomor 1 Tahun 2026**.
3.  **Peraturan BPOM Nomor 10 Tahun 2026 tentang Informasi Nilai Gizi
    pada Label Pangan Olahan**.
4.  Peraturan BPOM lain yang relevan dengan klaim pangan, bahan tambahan
    pangan, keamanan pangan, dan informasi label.

Status peraturan harus diperiksa melalui JDIH atau basis data peraturan
resmi sebelum dokumen dimasukkan ke knowledge base produksi.

## 15.3 Pelindungan data pribadi

**Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi**
menjadi referensi penting dalam pengelolaan akun, profil, data alergi,
preferensi, percakapan, dan informasi lain yang dapat mengidentifikasi
pengguna.

Penerapan produk perlu memperhatikan: - Tujuan pemrosesan. - Dasar
pemrosesan. - Persetujuan jika diperlukan. - Hak pengguna. - Keamanan
data. - Retensi dan penghapusan. - Penggunaan penyedia layanan pihak
ketiga. - Transfer data jika relevan.

Daftar ini merupakan titik awal kajian kepatuhan, bukan pendapat hukum
final.

------------------------------------------------------------------------

# 16. Rekomendasi Arsitektur Teknologi

Stack akhir tidak dikunci. Tim dapat memilih teknologi yang paling
sesuai setelah evaluasi kebutuhan, kemampuan tim, biaya, keamanan, dan
performa.

## 16.1 Komponen utama

  -----------------------------------------------------------------------
  Lapisan                 Kandidat                Fungsi
  ----------------------- ----------------------- -----------------------
  Android app             Kotlin/Android atau     Antarmuka dan interaksi
                          framework yang sesuai   pengguna

  Camera                  CameraX atau solusi     Mengambil foto
                          setara                  

  On-device vision        Google ML Kit           OCR, barcode, image
                                                  labeling, object
                                                  detection

  AI model                DeepSeek API            Vision, reasoning,
                                                  chat, JSON output, tool
                                                  calls

  Backend                 TypeScript              API dan orkestrasi

  Database                PostgreSQL atau setara  Data pengguna, makanan,
                                                  nutrisi, scan, jurnal

  Vector search           pgvector atau vector    Retrieval dokumen RAG
                          database lain           

  Object storage          Cloud object storage    Penyimpanan gambar
                                                  dengan kontrol akses

  Website                 Framework web yang      Edukasi, learning
                          sesuai                  center, dan rekap

  Analytics               Product analytics yang  Pengukuran penggunaan
                          sesuai                  dan kualitas
  -----------------------------------------------------------------------

## 16.2 DeepSeek

Dokumentasi DeepSeek yang perlu menjadi acuan: - Vision. - JSON
Output. - Tool Calls. - ASR. - TTS. - Context Caching. - File API jika
diperlukan.

Model yang tercantum pada dokumentasi saat penyusunan: -
`deepseek-flash` - `deepseek-v4-pro`

`deepseek-flash` mendukung input gambar, JSON Output, dan Tool Calls
berdasarkan dokumentasi model yang tersedia. Nama model, kemampuan,
harga, batas, dan kebijakan API harus diperiksa kembali saat
implementasi.

Rekomendasi penggunaan: - Vision untuk membantu identifikasi dan
pemahaman gambar. - Chat/reasoning untuk menjawab pertanyaan. - Tool
Calls untuk memanggil pencarian makanan, kalkulasi nutrisi, dan
retrieval. - JSON Output untuk respons terstruktur. - ASR untuk mengubah
suara menjadi teks. - TTS untuk membacakan jawaban.

API Key wajib disimpan di backend, bukan di aplikasi Android.

## 16.3 Google ML Kit

ML Kit dapat membantu: - Text Recognition/OCR. - Barcode Scanning. -
Image Labeling. - Object Detection and Tracking.

Batasan penting: - Image labeling umum bukan model khusus pengenalan
menu makanan Indonesia. - Object detection mendeteksi objek, bukan
menghitung kandungan nutrisi. - OCR dapat salah membaca teks atau
angka. - Barcode hanya mengidentifikasi kode; data nutrisi harus dicari
dari katalog produk. - Kemampuan on-device harus diuji pada berbagai
perangkat.

Untuk identifikasi makanan yang kompleks, DeepSeek Vision atau model
khusus pengenalan makanan dapat dievaluasi. Hasilnya tetap harus
dikonfirmasi dan dicocokkan dengan database.

## 16.4 Backend TypeScript

Backend menjadi pusat: - Autentikasi. - Manajemen pengguna. - Profil dan
preferensi. - Penyimpanan percakapan. - Orkestrasi DeepSeek. -
Pengelolaan gambar. - Pencarian database makanan. - Perhitungan
nutrisi. - RAG retrieval. - Voice processing. - Riwayat scan. - Food
Journal. - Logging dan monitoring.

Contoh pembagian modul: - `auth` - `users` - `profiles` -
`food-catalog` - `nutrition-data` - `food-recognition` -
`scan-history` - `ai-assistant` - `rag` - `voice` - `food-journal` -
`nutrition-summary` - `content-management` - `analytics`

## 16.5 Alur AI Orchestration

Backend tidak boleh hanya meneruskan semua pertanyaan langsung ke model.

Alur yang disarankan: 1. Terima permintaan. 2. Identifikasi intent. 3.
Ambil konteks percakapan yang relevan. 4. Ambil konteks profil yang
relevan. 5. Tentukan tool yang dibutuhkan. 6. Jalankan query database
atau retrieval. 7. Kirim konteks terkurasi ke DeepSeek. 8. Validasi
respons. 9. Simpan hasil sesuai pengaturan pengguna. 10. Kembalikan
respons ke aplikasi.

Contoh tool internal: - `search_food` - `get_food_details` -
`get_nutrients` - `calculate_nutrition` - `compare_foods` -
`search_knowledge` - `search_regulations` - `get_user_preferences` -
`create_journal_entry` - `get_scan_result`

Model hanya meminta tool. Backend tetap mengontrol izin, validasi, dan
eksekusinya.

------------------------------------------------------------------------

# 17. Rancangan Data Utama

Struktur berikut merupakan rancangan awal untuk diskusi developer. Skema
final perlu disesuaikan dengan kebutuhan query, relasi, keamanan, dan
skala.

## 17.1 Entitas utama

  Entitas                  Keterangan
  ------------------------ ----------------------------------
  `users`                  Akun pengguna
  `user_profiles`          Informasi dasar dan preferensi
  `user_allergies`         Data alergi
  `user_intolerances`      Data intoleransi
  `dietary_preferences`    Preferensi makanan
  `food_items`             Master katalog makanan
  `food_aliases`           Nama alternatif makanan
  `food_preparations`      Metode dan kondisi pengolahan
  `nutrients`              Master zat gizi
  `food_nutrients`         Nilai nutrisi per entri makanan
  `nutrition_sources`      Sumber komposisi pangan
  `serving_units`          Referensi satuan dan porsi
  `scans`                  Sesi pemindaian
  `scan_food_items`        Hasil identifikasi per komponen
  `conversations`          Ruang percakapan
  `messages`               Pesan pengguna dan AI
  `message_attachments`    Gambar atau lampiran
  `journal_entries`        Catatan konsumsi
  `journal_food_items`     Komponen makanan dalam jurnal
  `knowledge_documents`    Dokumen RAG
  `knowledge_chunks`       Potongan dokumen untuk retrieval
  `regulatory_documents`   Dokumen regulasi dan status
  `user_saved_items`       Makanan atau materi tersimpan

## 17.2 Field penting untuk data makanan

Minimal: - ID internal. - Nama makanan. - Nama lokal. - Sinonim. -
Kategori. - Bahan utama. - Metode pengolahan. - Kondisi mentah/matang. -
Basis berat. - Nilai nutrisi. - Sumber. - ID sumber. - Tahun/versi. -
Tanggal pembaruan. - Status validasi.

## 17.3 Field penting untuk hasil scan

-   ID scan.
-   User ID.
-   Waktu scan.
-   Lokasi penyimpanan gambar jika diperlukan.
-   Kandidat makanan.
-   Hasil konfirmasi pengguna.
-   Komponen makanan.
-   Porsi.
-   Metode pengolahan.
-   ID data nutrisi yang digunakan.
-   Hasil perhitungan.
-   Catatan ketidakpastian.
-   Status pemrosesan.

## 17.4 Prinsip penyimpanan

-   Pisahkan data makanan master dari hasil scan.
-   Pisahkan riwayat percakapan dari riwayat scan.
-   Pisahkan catatan konsumsi dari aktivitas scan.
-   Simpan referensi sumber pada setiap nilai nutrisi.
-   Jangan menyimpan gambar lebih lama daripada kebutuhan yang telah
    dijelaskan kepada pengguna.
-   Terapkan kontrol akses agar pengguna hanya dapat mengakses data
    miliknya.

------------------------------------------------------------------------

# 18. Keamanan, Etika, dan Batasan AI

## 18.1 Alergi

-   Profil alergi harus diprioritaskan.
-   AI tidak boleh merekomendasikan bahan yang tercatat sebagai alergen.
-   Foto tidak dapat memastikan ketiadaan alergen tersembunyi.
-   Kontaminasi silang tidak dapat dipastikan melalui gambar.
-   Jika komposisi tidak diketahui, sistem harus menyarankan pemeriksaan
    bahan atau label.

## 18.2 Batasan kesehatan

-   Aplikasi berfokus pada edukasi pangan dan gizi.
-   Jangan mendiagnosis penyakit.
-   Jangan menggantikan konsultasi dokter atau ahli gizi.
-   Hindari rekomendasi terapi.
-   Kebutuhan gizi individual memerlukan data dan metode yang sesuai
    serta validasi profesional.

## 18.3 Transparansi estimasi

Gunakan label seperti: - Data komposisi terverifikasi. - Berdasarkan
label produk. - Estimasi berdasarkan porsi pengguna. - Estimasi
berdasarkan resep. - Data belum tersedia.

Jangan menggunakan angka presisi berlebihan jika input dan sumber tidak
mendukung presisi tersebut.

## 18.4 Keamanan teknis

-   API Key tidak boleh ditanam di aplikasi.
-   Gunakan HTTPS.
-   Terapkan autentikasi dan otorisasi.
-   Batasi akses gambar.
-   Lindungi data sensitif.
-   Terapkan rate limiting.
-   Validasi semua output model.
-   Simpan log teknis tanpa membocorkan data pribadi.
-   Sediakan mekanisme penghapusan akun dan data sesuai ketentuan.

------------------------------------------------------------------------

# 19. Website dan Operasional Knowledge Base

Selain aplikasi, tim memerlukan proses pengelolaan konten dan data.

## 19.1 Content operations

Tim internal harus dapat: - Mengunggah dokumen. - Memeriksa sumber. -
Menambahkan metadata. - Mengatur versi. - Memperbarui dokumen. -
Menandai dokumen yang dicabut. - Memeriksa hasil chunking. - Menguji
retrieval. - Meninjau jawaban AI.

## 19.2 Review workflow

1.  Dokumen diperoleh dari sumber resmi atau ilmiah.
2.  Tim memeriksa kredibilitas dan relevansi.
3.  Dokumen dikategorikan.
4.  Metadata dilengkapi.
5.  Dokumen diproses ke knowledge base.
6.  Retrieval diuji dengan pertanyaan representatif.
7.  Ahli atau reviewer memeriksa jawaban penting.
8.  Dokumen diperbarui jika ada perubahan.

## 19.3 Pembaruan regulasi

Regulasi harus memiliki: - Nomor dan tahun. - Judul. - Lembaga
penerbit. - Tanggal penetapan. - Tanggal pengundangan. - Tanggal mulai
berlaku. - Status. - Peraturan yang diubah atau dicabut. - Sumber
resmi. - Tanggal pemeriksaan terakhir.

------------------------------------------------------------------------

# 20. Prioritas Pengembangan

Pembagian fase berikut adalah rekomendasi awal. Jadwal dan prioritas
final harus disesuaikan dengan kapasitas tim, hasil riset, dan kebutuhan
demonstrasi.

## Phase 0 --- Research and Validation

Fokus: - Riset masalah pengguna. - Riset kompetitor. - Validasi
kebutuhan fitur. - Audit sumber data nutrisi. - Validasi kualitas data
makanan Indonesia. - Uji kelayakan food recognition. - Uji kebutuhan
pengguna terhadap Voice Mode. - Review risiko dan regulasi. - Penyusunan
prototype.

Output: - Product requirement yang tervalidasi. - Daftar makanan awal. -
Sumber data terpilih. - User journey. - Prototype interaktif. - Rencana
uji model.

## Phase 1 --- Core MVP

Fokus pada pengalaman utama: - Onboarding ringkas. - Progressive Profile
dasar. - Beranda. - AI Food Scanner. - Konfirmasi identifikasi. -
Konfirmasi porsi. - Nutrition Analysis. - AI Assistant satu ruang
chat. - Food Knowledge. - Food Comparison dasar. - RAG dasar. - Sumber
informasi. - Scan History. - Koreksi hasil. - Penanganan ketidakpastian.

Voice Mode bergiliran dapat dimasukkan sebagai kemampuan opsional jika
kualitas dan biaya sudah memadai.

## Phase 2 --- Engagement and Learning

Fokus: - Voice Mode yang lebih matang. - Meal Assistant. - Food Label
OCR. - Barcode Scanner. - Food Journal opsional. - Nutrition Summary. -
Learning Center website. - Materi edukasi terstruktur. - Learning
Recap. - Personalisasi lebih lanjut.

## Phase 3 --- Advanced Experience

Fokus: - Real-time Voice Mode. - Streaming speech recognition. -
Kemampuan menyela respons AI. - Model pengenalan makanan khusus. -
Peningkatan estimasi porsi. - Analitik pembelajaran lanjutan. -
Integrasi sumber data tambahan. - Pengembangan kerja sama dengan
institusi atau mitra.

------------------------------------------------------------------------

# 21. User Flow Utama

## 21.1 Flow Scan Makanan

`Beranda → Scan → Ambil Foto → AI Recognition → Konfirmasi Makanan → Konfirmasi Porsi → Nutrition Database → Nutrition Result → Tanya AI / Simpan ke Riwayat`

## 21.2 Flow AI Assistant

`Asisten → New Chat → Ketik Pertanyaan / Quick Action → Intent Detection → RAG dan/atau Database Query → DeepSeek → Validasi → Jawaban + Sumber`

## 21.3 Flow Food Comparison

`Asisten → Bandingkan → Pilih Makanan A → Pilih Makanan B → Tentukan Basis Porsi → Ambil Data Nutrisi → Tampilkan Perbandingan → Penjelasan AI`

## 21.4 Flow Voice Mode

`Asisten → Mikrofon → Listening → Transkripsi → AI Processing → Jawaban → TTS → Pengguna Melanjutkan`

## 21.5 Flow Food Journal

`Riwayat → Jurnal → Tambah Catatan → Input Manual / Impor Scan / Voice Logging → Konfirmasi Porsi dan Waktu → Simpan`

## 21.6 Flow Personalisasi

`Pengguna Menggunakan Fitur → Sistem Meminta Informasi yang Relevan → Pengguna Menyetujui → Profil Diperbarui → AI Menggunakan Konteks yang Relevan`

------------------------------------------------------------------------

# 22. Skenario Demonstrasi Produk untuk Investor

Demo sebaiknya memperlihatkan satu perjalanan pengguna yang utuh. Jangan
hanya menunjukkan banyak layar yang tidak saling terhubung.

## Skenario A --- Food Scanner

1.  Pengguna membuka aplikasi.
2.  Beranda menampilkan tombol Scan.
3.  Pengguna memotret sepiring makanan.
4.  Sistem mengidentifikasi beberapa komponen.
5.  Pengguna mengonfirmasi hasil.
6.  Pengguna memilih porsi.
7.  Sistem menampilkan estimasi nutrisi dengan sumber data.
8.  Pengguna membuka penjelasan lebih lanjut.

Nilai yang ditunjukkan: kamera, AI vision, database nutrisi, dan
visualisasi hasil.

## Skenario B --- AI Assistant

1.  Pengguna membuka Asisten.
2.  Pengguna bertanya tentang protein pada makanan yang baru dipindai.
3.  AI menggunakan konteks hasil scan.
4.  AI mengambil informasi dari database dan RAG.
5.  AI menjelaskan fungsi protein.
6.  AI menampilkan sumber informasi.

Nilai yang ditunjukkan: RAG, konteks percakapan, dan transparansi
sumber.

## Skenario C --- Food Comparison

1.  Pengguna menekan chip Bandingkan.
2.  Pengguna memilih tempe dan tahu.
3.  Sistem mengambil nilai nutrisi dengan basis porsi yang sama.
4.  AI menjelaskan perbedaan.
5.  Aplikasi menampilkan tabel visual.

Nilai yang ditunjukkan: AI tool orchestration dan kalkulasi berbasis
data.

## Skenario D --- Voice Interaction

1.  Pengguna menekan mikrofon.
2.  Pengguna bertanya secara lisan.
3.  AI memproses pertanyaan.
4.  AI menjawab melalui teks dan suara.

Nilai yang ditunjukkan: multimodal interaction.

## Skenario E --- Personalized Experience

1.  Pengguna mengatur alergi atau preferensi.
2.  Pengguna meminta rekomendasi makanan.
3.  AI mempertimbangkan informasi profil.
4.  Sistem menunjukkan bagaimana preferensi memengaruhi jawaban.

Nilai yang ditunjukkan: personalization dan safety-aware AI.

**Catatan demo:** gunakan dataset makanan yang sudah diverifikasi dan
foto yang telah diuji. Jangan menampilkan angka nutrisi yang tidak
memiliki sumber. Siapkan jalur demonstrasi cadangan jika koneksi atau
API mengalami gangguan.

------------------------------------------------------------------------

# 23. Indikator Keberhasilan Produk

Target angka belum ditentukan. Tim perlu mengukur baseline melalui
pengujian awal sebelum menetapkan target.

## 23.1 Product metrics

-   Jumlah scan berhasil.
-   Persentase hasil scan yang dikonfirmasi pengguna.
-   Persentase hasil yang dikoreksi.
-   Waktu dari pengambilan foto sampai hasil.
-   Jumlah percakapan AI.
-   Jumlah pengguna yang menggunakan quick action.
-   Jumlah pengguna yang kembali menggunakan Scanner.
-   Penggunaan Voice Mode.
-   Aktivasi Food Journal.
-   Penggunaan materi edukasi.

## 23.2 AI quality metrics

-   Food identification accuracy.
-   Precision dan recall untuk komponen makanan.
-   Persentase kecocokan dengan database nutrisi.
-   Nutrition calculation correctness.
-   RAG retrieval relevance.
-   Answer groundedness.
-   Citation correctness.
-   Persentase jawaban yang menyatakan ketidakpastian dengan benar.
-   Voice transcription quality.
-   TTS completion rate.

## 23.3 User experience metrics

-   Keberhasilan menyelesaikan scan tanpa bantuan.
-   Waktu menyelesaikan tugas.
-   Tingkat pemahaman hasil nutrisi.
-   Tingkat kepuasan terhadap AI Assistant.
-   Kemudahan menemukan riwayat.
-   Kemudahan mengoreksi hasil.
-   Tingkat keberhasilan penggunaan Voice Mode.

------------------------------------------------------------------------

# 24. Risiko Produk dan Mitigasi

  -----------------------------------------------------------------------
  Risiko                  Dampak                  Mitigasi
  ----------------------- ----------------------- -----------------------
  Salah mengenali makanan Informasi gizi salah    Konfirmasi pengguna dan
                                                  kandidat alternatif

  Porsi tidak akurat      Estimasi nutrisi        Input porsi dan
                          meleset                 penjelasan
                                                  ketidakpastian

  Makanan campuran sulit  Komponen terlewat       Deteksi per komponen
  dikenali                                        dan koreksi manual

  Data makanan tidak      Hasil tidak lengkap     TKPI, USDA, label
  tersedia                                        produk, dan status data
                                                  kosong

  AI berhalusinasi        Informasi menyesatkan   RAG, tool calls,
                                                  validasi output

  Alergen tersembunyi     Risiko keselamatan      Peringatan dan larangan
                                                  klaim aman berdasarkan
                                                  foto

  OCR salah membaca       Informasi label keliru  Konfirmasi hasil
                                                  ekstraksi

  Barcode tidak ditemukan Informasi produk tidak  Input manual dan foto
                          tersedia                label

  API lambat atau gagal   Pengalaman buruk        Retry, timeout,
                                                  fallback, dan status
                                                  pemrosesan

  Biaya AI meningkat      Beban operasional       Optimasi token, cache,
                                                  batas gambar, dan
                                                  pemilihan model

  Data pribadi bocor      Risiko privasi          Enkripsi, kontrol
                                                  akses, minimisasi data

  Dokumen regulasi usang  Jawaban hukum salah     Versioning dan review
                                                  regulasi berkala
  -----------------------------------------------------------------------

------------------------------------------------------------------------

# 25. Hal yang Belum Diputuskan

Hal berikut tidak boleh dianggap final sebelum riset dan diskusi tim.

## 25.1 Product decisions

-   Target pengguna prioritas.
-   Segmentasi pasar.
-   Model bisnis.
-   Fitur premium jika ada.
-   Cakupan makanan pada peluncuran.
-   Apakah aplikasi membutuhkan akun sebelum scan.
-   Kebijakan penyimpanan foto.
-   Cakupan website pada versi pertama.

## 25.2 Technical decisions

-   Framework Android.
-   Framework website.
-   Database dan vector database.
-   Object storage.
-   Sistem autentikasi.
-   Model vision final.
-   Strategi food recognition.
-   Metode estimasi porsi.
-   Sistem observability.
-   Kebijakan retensi data.
-   Infrastruktur deployment.

## 25.3 Nutrition and safety decisions

-   Ahli gizi atau reviewer yang terlibat.
-   Cakupan data TKPI yang akan diolah.
-   Sumber pelengkap.
-   Standar konversi porsi.
-   Metode perhitungan resep.
-   Daftar alergen yang digunakan.
-   Kebijakan rekomendasi untuk pengguna dengan kondisi kesehatan
    tertentu.
-   Mekanisme validasi konten edukasi.

## 25.4 Research decisions

-   Riset kompetitor.
-   Wawancara calon pengguna.
-   Uji kegunaan prototipe.
-   Uji akurasi pengenalan makanan.
-   Uji kualitas estimasi porsi.
-   Uji kualitas jawaban RAG.
-   Riset willingness to pay.
-   Riset potensi kemitraan.

------------------------------------------------------------------------

# 26. Rencana Riset Lanjutan

Riset sebaiknya berjalan sebelum dan selama pengembangan.

  -----------------------------------------------------------------------
  Area                    Pertanyaan riset        Output
  ----------------------- ----------------------- -----------------------
  User research           Masalah apa yang paling Persona dan kebutuhan
                          sering dialami          
                          pengguna?               

  Competitor research     Apa keunggulan dan      Peta kompetitor
                          kelemahan aplikasi      
                          sejenis?                

  Food dataset            Seberapa lengkap TKPI   Dataset awal
                          untuk makanan target?   

  Computer vision         Seberapa akurat model   Benchmark
                          mengenali makanan       
                          lokal?                  

  Portion estimation      Bagaimana estimasi      Metode input porsi
                          porsi yang paling       
                          layak?                  

  Nutrition validation    Apakah hasil kalkulasi  Laporan validasi
                          sesuai sumber?          

  RAG evaluation          Apakah jawaban AI       Evaluation dataset
                          sesuai dokumen?         

  Legal research          Regulasi apa yang harus Regulatory register
                          dimasukkan?             

  Privacy research        Data apa yang perlu     Privacy requirements
                          dikumpulkan?            

  Business research       Siapa pengguna dan      Business model
                          pembeli potensial?      hypothesis
  -----------------------------------------------------------------------

## 26.1 Riset dataset pengenalan makanan

Tim perlu mengumpulkan contoh foto makanan Indonesia dengan variasi: -
Sudut pengambilan. - Pencahayaan. - Wadah. - Porsi. - Metode
pengolahan. - Komponen makanan. - Makanan campuran. - Kemiripan visual
antarmakanan.

Data uji harus terpisah dari data pelatihan atau data referensi. Jangan
hanya menguji model pada foto yang digunakan ketika pengembangan.

## 26.2 Riset kualitas RAG

Siapkan pertanyaan uji yang mencakup: - Pertanyaan dasar zat gizi. -
Pertanyaan perbandingan. - Pertanyaan berdasarkan pedoman. - Pertanyaan
tentang label. - Pertanyaan tentang regulasi. - Pertanyaan yang
sumbernya tidak tersedia. - Pertanyaan yang mengandung premis keliru.

Evaluasi bukan hanya apakah jawaban terdengar bagus, tetapi apakah
jawaban didukung sumber yang benar.

------------------------------------------------------------------------

# 27. Glosarium

  ---------------------------------------------------------------------
  Istilah                            Pengertian
  ---------------------------------- ----------------------------------
  Food Recognition                   Proses mengenali jenis atau
                                     komponen makanan dari gambar

  Nutrition Analysis                 Penghitungan atau estimasi
                                     kandungan gizi

  Structured Database                Database dengan struktur dan field
                                     yang jelas

  RAG                                Teknik mengambil informasi dari
                                     sumber eksternal sebelum AI
                                     menyusun jawaban

  OCR                                Teknologi membaca teks dari gambar

  Barcode Scanning                   Proses membaca kode produk

  STT/ASR                            Mengubah ucapan menjadi teks

  TTS                                Mengubah teks menjadi suara

  Progressive Profiling              Pengumpulan informasi pengguna
                                     secara bertahap

  Food Journal                       Catatan makanan yang benar-benar
                                     dikonsumsi

  Scan History                       Riwayat aktivitas pemindaian

  Nutrition Summary                  Ringkasan nutrisi dari catatan
                                     konsumsi

  Tool Calling                       Mekanisme model meminta backend
                                     menjalankan fungsi tertentu

  Grounded Answer                    Jawaban yang didukung oleh sumber
                                     atau data yang tersedia

  Confidence                         Indikator keyakinan model terhadap
                                     hasil tertentu, bukan jaminan
                                     kebenaran
  ---------------------------------------------------------------------

------------------------------------------------------------------------

# 28. Daftar Referensi Awal

Daftar berikut menjadi titik awal riset dan pengembangan. Tim tetap
perlu memeriksa pembaruan dokumen sebelum implementasi produksi.

## 28.1 Data dan pedoman nutrisi

1.  Kementerian Kesehatan Republik Indonesia. (2020). *Tabel Komposisi
    Pangan Indonesia (TKPI).*\
    https://repository.kemkes.go.id/book/668

2.  Kementerian Kesehatan Republik Indonesia. (2024). *Isi Piringku,
    Panduan Kebutuhan Gizi Seimbang Harian.*\
    https://ayosehat.kemkes.go.id/isi-piringku-kebutuhan-gizi-harian-seimbang

3.  U.S. Department of Agriculture. *FoodData Central: Data
    Documentation.*\
    https://fdc.nal.usda.gov/data-documentation/

4.  U.S. Department of Agriculture. *FoodData Central API Guide.*\
    https://fdc.nal.usda.gov/api-guide/

5.  World Health Organization. *Healthy Diet.*\
    https://www.who.int/news-room/fact-sheets/detail/healthy-diet

## 28.2 Regulasi dan pelindungan data

6.  Republik Indonesia. *Undang-Undang Nomor 18 Tahun 2012 tentang
    Pangan.*\
    https://peraturan.bpk.go.id/Details/39100/uu-no-18-tahun-2012

7.  Republik Indonesia. *Peraturan Pemerintah Nomor 86 Tahun 2019
    tentang Keamanan Pangan.*\
    https://peraturan.bpk.go.id/Details/129230/pp-no-86-tahun-2019

8.  Republik Indonesia. *Peraturan Pemerintah Nomor 1 Tahun 2026 tentang
    Perubahan atas PP Nomor 86 Tahun 2019 tentang Keamanan Pangan.*\
    https://peraturan.bpk.go.id/Details/348700/pp-no-1-tahun-2026

9.  Badan Pengawas Obat dan Makanan. *Peraturan BPOM Nomor 10 Tahun 2026
    tentang Informasi Nilai Gizi pada Label Pangan Olahan.*\
    https://peraturan.bpk.go.id/Details/357840/peraturan-bpom-no-10-tahun-2026-informasi-nilai-gizi-pada-label-pangan-olahan

10. Republik Indonesia. *Undang-Undang Nomor 27 Tahun 2022 tentang
    Pelindungan Data Pribadi.*\
    https://peraturan.bpk.go.id/Details/229798/uu-no-27-tahun-

## 28.3 Dokumentasi teknologi

11. DeepSeek. *Vision.*\
    https://api-docs.deepseek.com/guides/vision/

12. DeepSeek. *JSON Output.*\
    https://api-docs.deepseek.com/guides/json_mode/

13. DeepSeek. *Tool Calls.*\
    https://api-docs.deepseek.com/guides/tool_calls/

14. DeepSeek. *Speech to Text.*\
    https://api-docs.deepseek.com/guides/asr/

15. DeepSeek. *Text to Speech.*\
    https://api-docs.deepseek.com/guides/tts/

16. DeepSeek. *Models and Pricing.*\
    https://api-docs.deepseek.com/quick_start/pricing/

17. Google. *ML Kit Guides.*\
    https://developers.google.com/ml-kit/guides

18. Google. *Text Recognition on Android.*\
    https://developers.google.com/ml-kit/vision/text-recognition/v2/android

19. Google. *Image Labeling on Android.*\
    https://developers.google.com/ml-kit/vision/image-labeling/android

20. Google. *Object Detection and Tracking on Android.*\
    https://developers.google.com/ml-kit/vision/object-detection/android

21. Google. *Barcode Scanning on Android.*\
    https://developers.google.com/ml-kit/vision/barcode-scanning/android

------------------------------------------------------------------------

# 29. Kesimpulan dan Arah Pengembangan

SEPORSEE dibangun dengan satu prioritas yang jelas: **memudahkan
pengguna memahami makanan melalui pemindaian cerdas dan Asisten AI yang
didukung data nutrisi serta pedoman terkurasi.**

Struktur produk yang menjadi acuan awal:

  Bagian    Fungsi
  --------- ----------------------------------------------
  Beranda   Akses cepat, scan, recent scans, dan insight
  Asisten   Satu ruang chat untuk seluruh kemampuan AI
  Scan      Pengenalan makanan dan analisis nutrisi
  Riwayat   Riwayat scan dan Food Journal opsional
  Profil    Personalisasi bertahap

Food Journal dan Nutrition Summary bersifat opsional. Voice Mode
tersedia dalam bentuk komunikasi bergiliran pada versi awal dan dapat
dikembangkan menjadi real-time. Website mendukung edukasi dan rekap
pembelajaran.

Fondasi teknis menggunakan kombinasi: - DeepSeek untuk AI reasoning,
vision, JSON, tool calls, ASR, dan TTS. - Google ML Kit untuk kebutuhan
OCR, barcode, image labeling, dan object detection. - Backend TypeScript
untuk orkestrasi. - Database nutrisi terstruktur untuk angka komposisi
pangan. - RAG untuk edukasi, pedoman, regulasi, dan referensi.

Keberhasilan produk tidak hanya ditentukan oleh kemampuan AI mengenali
foto. Produk harus mampu menghubungkan identifikasi dengan data nutrisi
yang sesuai, menjelaskan ketidakpastian, menjaga keamanan pengguna, dan
memberikan sumber informasi yang dapat diperiksa.

**Prioritas berikutnya bukan langsung membuat seluruh fitur.
Prioritasnya adalah memvalidasi kualitas data makanan, akurasi
pengenalan, metode estimasi porsi, kebutuhan pengguna, serta kualitas
jawaban AI.**

Setelah dokumen ini disepakati, tahapan berikutnya adalah: 1. Product
sitemap. 2. User flow per fitur. 3. Screen inventory dan spesifikasi
tiap layar. 4. Wireframe. 5. Design system. 6. Prompt desain SVG untuk
seluruh layar utama. 7. Prototype interaktif. 8. Rencana pengembangan
dan pengujian.

------------------------------------------------------------------------

Dokumen ini merupakan acuan awal yang dapat direvisi setelah riset
pengguna, validasi ahli gizi, evaluasi regulasi, uji teknologi, dan
keputusan bisnis.

------------------------------------------------------------------------

# 30. Brand Foundation dan Narasi SEPORSEE

Bagian ini menjadi acuan awal agar nama brand, positioning, pengalaman
aplikasi, dan presentasi investor menyampaikan satu identitas yang
konsisten.

## 30.1 Brand essence

**Food understanding through intelligent scanning and trusted nutrition
knowledge.**

Dalam bahasa Indonesia: membantu pengguna memahami makanan melalui
pemindaian cerdas dan pengetahuan gizi yang dapat ditelusuri.

Ini merupakan rumusan konsep, bukan tagline final.

## 30.2 Positioning statement

Untuk masyarakat yang ingin memahami makanan dan kandungan gizinya
dengan lebih mudah, **SEPORSEE** merupakan aplikasi mobile pemindai
makanan dan Asisten AI yang menghubungkan pengenalan makanan, data
komposisi pangan, serta pedoman terkurasi. Berbeda dari chatbot umum,
SEPORSEE dirancang untuk menggabungkan hasil pemindaian dengan data
nutrisi terstruktur dan sumber pengetahuan yang dapat diperiksa.

Positioning ini masih perlu diuji melalui riset kompetitor dan wawancara
pengguna.

## 30.3 Unique value proposition

Nilai pembeda yang perlu dibangun dan dibuktikan:

1.  **Scan-to-understand workflow:** pengguna tidak berhenti pada
    identifikasi foto, tetapi dapat memahami estimasi kandungan gizi dan
    alasan di baliknya.
2.  **Nutrition data grounding:** angka nutrisi berasal dari basis data
    terstruktur, bukan hasil tebakan model bahasa.
3.  **Curated AI assistant:** pertanyaan pengguna dijawab dengan bantuan
    pedoman dan dokumen yang telah dikurasi.
4.  **Contextual conversation:** pengguna dapat melanjutkan pertanyaan
    berdasarkan makanan yang baru dipindai.
5.  **Progressive personalization:** informasi profil dikumpulkan secara
    bertahap dan digunakan ketika relevan.
6.  **Multimodal interaction:** pengguna dapat menggunakan teks, gambar,
    dan Voice Mode.

Setiap nilai pembeda perlu didukung hasil uji produk. Jangan mengklaim
SEPORSEE paling akurat atau paling lengkap sebelum ada benchmark yang
membuktikannya.

## 30.4 Product promise

> Dari foto makanan, pengguna memperoleh identifikasi yang dapat
> dikonfirmasi, estimasi gizi yang memiliki dasar data, dan penjelasan
> yang dapat ditelusuri.

Janji ini sengaja tidak menyebut hasil sebagai pengukuran laboratorium
atau angka pasti.

## 30.5 Brand experience principles

Setiap layar SEPORSEE sebaiknya memenuhi prinsip berikut:

-   **Clarity:** pengguna selalu memahami apa yang sedang dilakukan
    aplikasi.
-   **Confidence with evidence:** informasi penting dilengkapi sumber
    atau keterangan dasar estimasi.
-   **Correction by user:** pengguna dapat memperbaiki hasil
    identifikasi dan porsi.
-   **Progressive disclosure:** informasi ditampilkan bertahap, dari
    ringkasan menuju detail.
-   **Low-friction interaction:** fitur utama dapat diakses tanpa banyak
    langkah.
-   **Context continuity:** hasil scan dapat diteruskan ke Asisten tanpa
    pengguna mengulang informasi.
-   **Privacy by design:** data profil dan aktivitas hanya digunakan
    sesuai kebutuhan dan izin.

## 30.6 Narasi singkat untuk presentasi

**Versi 15 detik:**

SEPORSEE adalah aplikasi mobile yang membantu pengguna mengenali makanan
melalui kamera, memperoleh estimasi kandungan gizinya, dan memahami
informasi tersebut melalui Asisten AI berbasis data nutrisi serta
pedoman terkurasi.

**Versi 30 detik:**

SEPORSEE menggabungkan pemindai makanan cerdas dan Asisten AI dalam satu
aplikasi. Pengguna dapat memotret makanan, mengonfirmasi hasil
identifikasi dan porsinya, lalu memperoleh estimasi kandungan gizi
berdasarkan basis data komposisi pangan. Pengguna juga dapat bertanya,
membandingkan makanan, mempelajari zat gizi, dan memahami pedoman pangan
melalui Asisten AI yang mengambil informasi dari sumber terkurasi. Fokus
SEPORSEE adalah membuat informasi gizi lebih mudah dipahami, transparan,
dan relevan bagi pengguna.

**Versi satu kalimat:**

SEPORSEE mengubah pemindaian makanan menjadi pengalaman memahami gizi
yang interaktif, berbasis data, dan didukung Asisten AI.

## 30.7 Batas klaim brand

Hindari klaim berikut sebelum ada bukti: - "Akurasi 100%." - "Mengetahui
seluruh kandungan gizi hanya dari foto." - "Memastikan makanan aman
untuk alergi." - "Menggantikan ahli gizi." - "Memberikan diagnosis
kesehatan." - "Menghitung kebutuhan gizi secara pasti tanpa data yang
cukup."

Gunakan klaim yang dapat dipertanggungjawabkan: - "Mengenali kandidat
makanan." - "Memberikan estimasi kandungan gizi." - "Membantu memahami
informasi nutrisi." - "Menampilkan sumber data yang digunakan." -
"Menyesuaikan penjelasan berdasarkan preferensi pengguna."

------------------------------------------------------------------------

# 31. Kriteria Penerimaan Produk Inti (Product Acceptance Criteria)

Bagian ini membantu tim membedakan fitur yang sekadar terlihat pada
desain dengan fitur yang benar-benar dapat digunakan.

## 31.1 Food Scanner

Fitur dapat dianggap siap diuji apabila: - Pengguna dapat mengambil foto
atau memilih gambar. - Sistem menampilkan kandidat identifikasi. -
Pengguna dapat mengonfirmasi dan mengoreksi nama makanan. - Komponen
makanan dapat ditambahkan atau dihapus. - Pengguna dapat memasukkan atau
mengubah porsi. - Sistem menyebutkan sumber data nutrisi. - Hasil diberi
keterangan estimasi dan keterbatasan. - Hasil dapat disimpan ke
Riwayat. - Kegagalan identifikasi memiliki jalur pemulihan yang jelas.

## 31.2 AI Assistant

Fitur dapat dianggap siap diuji apabila: - Pengguna dapat memulai
percakapan baru. - Pengguna dapat mengirim teks dan gambar. - Asisten
dapat menggunakan konteks hasil scan yang dipilih. - Pertanyaan nutrisi
dapat mengambil data dari sumber yang sesuai. - Jawaban berbasis dokumen
menampilkan sumber. - Asisten menyatakan keterbatasan ketika sumber
tidak cukup. - Hasil perbandingan dapat ditampilkan secara
terstruktur. - Pengguna dapat menghapus atau melanjutkan percakapan.

## 31.3 Voice Mode

Fitur dapat dianggap siap diuji apabila: - Pengguna secara eksplisit
mengaktifkan mikrofon. - Audio dapat ditranskripsikan. - Pengguna dapat
memeriksa atau mengoreksi transkrip jika diperlukan. - Jawaban AI dapat
dibacakan. - Pengguna dapat menghentikan pemutaran. - Kegagalan jaringan
atau transkripsi memiliki pesan yang jelas. - Pengguna tetap dapat
menggunakan aplikasi tanpa mengaktifkan suara.

## 31.4 Riwayat

Fitur dapat dianggap siap diuji apabila: - Hasil scan tersimpan sebagai
aktivitas scan. - Scan tidak otomatis dianggap sebagai makanan yang
dikonsumsi. - Pengguna dapat membuka kembali hasil. - Pengguna dapat
menghapus data. - Food Journal hanya mencatat konsumsi setelah pengguna
menambahkan atau mengonfirmasinya. - Nutrition Summary hanya menghitung
data jurnal yang tersedia.

## 31.5 Personalisasi

Fitur dapat dianggap siap diuji apabila: - Pengguna dapat melewati data
profil yang tidak wajib. - Data alergi dan preferensi dapat
diperbarui. - Asisten hanya menerima konteks profil yang relevan. -
Pengguna dapat menghapus data profil. - Sistem tidak mengklaim makanan
aman hanya dari hasil foto.

------------------------------------------------------------------------

# 32. Catatan Pengelolaan Dokumen

-   Versi 1.0 merupakan blueprint awal sebelum nama brand ditetapkan.
-   Versi 1.1 mengintegrasikan brand SEPORSEE, judul produk,
    positioning, narasi brand, dan kriteria penerimaan produk.
-   Nama brand SEPORSEE diperlakukan sebagai keputusan tim.
-   Tagline, nama AI Assistant, logo, warna, dan identitas visual masih
    terbuka.
-   Klaim akurasi, kelengkapan data, dan manfaat produk harus mengikuti
    hasil pengujian.
-   Seluruh sumber nutrisi, pedoman, dan regulasi harus diverifikasi
    kembali sebelum digunakan dalam produk produksi.

------------------------------------------------------------------------

**Akhir dokumen --- SEPORSEE Product Blueprint & PRD v1.1**
