/**
 * Teks resmi Syarat & Ketentuan dan Kebijakan Privasi seporsee (v1.0.0)
 * selaras dengan UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi (UU PDP)
 * serta arsitektur retensi foto 10 hari, pembersihan EXIF, dan batas edukasi non-medis.
 */
export interface LegalBaselineDoc {
  readonly kind: 'terms' | 'privacy';
  readonly version: string;
  readonly effectiveOn: string;
  readonly title: string;
  readonly body: string;
}

export const LEGAL_BASELINE_DOCS: readonly LegalBaselineDoc[] = [
  {
    kind: 'terms',
    version: '1.0.0',
    effectiveOn: '2026-12-01',
    title: 'Syarat dan Ketentuan Penggunaan seporsee',
    body: [
      'Syarat dan Ketentuan ini mengatur penggunaan aplikasi seluler dan layanan backend seporsee.',
      '',
      '1. Ruang Lingkup Edukasi Gizi (Bukan Nasihat Medis)',
      'seporsee adalah alat bantu edukasi gizi harian untuk membaca label nilai gizi, memperkirakan komposisi hidangan, mencatat jurnal makan, dan merujuk pedoman gizi resmi Indonesia (Kemenkes RI, BPOM, dan Badan Gizi Nasional). Seluruh hasil estimasi, ringkasan, dan jawaban Asisten Gizi AI bersifat informasi edukatif umum, bukan diagnosis, resep terapi, maupun pengganti konsultasi dokter atau ahli gizi terdaftar.',
      '',
      '2. Akun, Verifikasi, dan Keamanan',
      'Pengguna wajib memberikan alamat email aktif saat mendaftar atau menggunakan akun Google yang sah. Pengguna bertanggung jawab menjaga kerahasiaan kata sandi, kode OTP, dan perangkat yang terhubung. seporsee menerapkan pembatasan percobaan masuk dan dapat mencabut sesi apabila terdeteksi penggunaan ulang token yang tidak sah.',
      '',
      '3. Pemindaian Makanan, Label Gizi, dan Konfirmasi Pengguna',
      'Kandidat makanan dari analisis gambar bersifat usulan awal. Pengguna wajib meninjau dan mengonfirmasi nama hidangan, cara olah, porsi, atau angka label gizi sebelum menyimpannya ke jurnal melalui tombol "Tambahkan ke Jurnal". Estimasi nutrisi hidangan bergantung pada takaran porsi dan variasi cara pengolahan.',
      '',
      '4. Retensi Foto Server 10 Hari',
      'Foto makanan yang diunggah ke server hanya disimpan secara privat maksimal 10 hari sejak entri jurnal disimpan, lalu dihapus otomatis dari server. Data ringkasan gizi jurnal tetap tersimpan pada akun hingga pengguna menghapusnya, sedangkan salinan lokal tetap berada di penyimpanan privat perangkat pengguna.',
      '',
      '5. Larangan Penyalahgunaan',
      'Pengguna dilarang mengunggah konten ilegal, memanipulasi permintaan API untuk mengakses data akun lain, atau menyalahgunakan fitur AI di luar tujuan edukasi gizi.',
      '',
      '6. Perubahan Layanan dan Hukum yang Berlaku',
      'seporsee dapat memperbarui dokumen ini dengan versi dan tanggal efektif baru. Ketentuan ini tunduk pada hukum Republik Indonesia.',
    ].join('\n'),
  },
  {
    kind: 'privacy',
    version: '1.0.0',
    effectiveOn: '2026-12-01',
    title: 'Kebijakan Privasi seporsee',
    body: [
      'Kebijakan Privasi ini disusun sesuai Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi (UU PDP) dan menjelaskan cara seporsee mengumpulkan, memproses, melindungi, serta menghapus data pribadi Anda.',
      '',
      '1. Data Pribadi yang Dikumpulkan',
      '- Data identitas akun: alamat email terverifikasi, nama panggilan, identitas tautan Google (subject ID), serta catatan persetujuan dokumen legal.',
      '- Data preferensi & gizi (termasuk data spesifik kesehatan sesuai Pasal 4 UU PDP): fokus penggunaan, catatan alergi makanan, gaya penjelasan, entri jurnal makan, revisi pemindaian, dan riwayat percakapan Asisten Gizi AI.',
      '- Media foto makanan: hanya foto yang Anda pilih untuk dipindai atau disimpan. Metadata EXIF lokasi (GPS) otomatis dihapus di server sebelum disimpan.',
      '',
      '2. Dasar Hukum dan Tujuan Pemrosesan',
      'Pemrosesan data dilakukan berdasarkan persetujuan eksplisit Anda saat pendaftaran/onboarding untuk: autentikasi sesi, kalkulasi gizi deterministik, peringatan alergi, penyajian riwayat dan ringkasan Beranda (zona waktu Asia/Jakarta), serta jawaban Asisten Gizi AI berbasis referensi resmi.',
      '',
      '3. Masa Retensi Data',
      '- Foto makanan di server (penyimpanan objek privat): otomatis kedaluwarsa dan dihapus permanen setelah 10 hari sejak disimpan ke jurnal. Anda juga dapat menghapus satu foto atau seluruh foto server kapan saja melalui menu Profil Saya.',
      '- Data akun, jurnal gizi, dan percakapan: disimpan selama akun aktif hingga Anda menghapus entri atau mengajukan penghapusan akun permanen.',
      '- Kode OTP dan tantangan autentikasi: bersifat sementara dan dibersihkan otomatis setelah kedaluwarsa.',
      '',
      '4. Pemroses Data dan Layanan Infrastruktur',
      'seporsee tidak menjual data pribadi Anda. Infrastruktur operasional melibatkan penyedia berikut sesuai peran masing-masing: basis data PostgreSQL terenkripsi TLS (Supabase), penyimpanan objek privat tanpa akses publik (Cloudflare R2), pengiriman email OTP transaksional (Resend), verifikasi identitas Google (Google Cloud OAuth), serta pemrosesan AI sisi server (DeepSeek) tanpa mengirim kata sandi maupun token sesi Anda.',
      '',
      '5. Keamanan Data',
      'Kata sandi disimpan menggunakan Argon2id, token sesi dan OTP disimpan sebagai digest kriptografis, seluruh komunikasi API menggunakan HTTPS/TLS, dan setiap permintaan diotorisasi berdasarkan kepemilikan akun di server.',
      '',
      '6. Hak Subjek Data Pribadi (UU PDP)',
      'Anda berhak mengakses ringkasan data (menu Profil Saya), memperbarui profil dan preferensi/alergi, menghapus foto server, menarik persetujuan, serta menghapus akun beserta seluruh datanya secara permanen dengan bukti struk status penghapusan. Apabila terjadi kegagalan pelindungan data pribadi, pemberitahuan disampaikan sesuai ketentuan 3 x 24 jam UU PDP.',
      '',
      '7. Kontak Privasi',
      'Pertanyaan terkait privasi atau permintaan hak subjek data dapat dikirim ke pengelola layanan seporsee melalui noreply@mail.rafitesting.cloud atau saluran dukungan resmi aplikasi.',
    ].join('\n'),
  },
];
