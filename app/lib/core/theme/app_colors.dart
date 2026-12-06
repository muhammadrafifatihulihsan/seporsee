import 'package:flutter/material.dart';

/// Palet warna resmi Warm Lime–Mint yang menjadi identitas visual seporsee.
///
/// Seluruh token warna diselaraskan dengan panduan sistem desain antarmuka
/// agar tampilan Web dan Android konsisten.
abstract final class AppColors {
  /// Latar kanvas utama aplikasi yang bernuansa Alabaster hangat (`#FAFBF7`).
  static const Color canvas = Color(0xFFFAFBF7);

  /// Permukaan kartu dan panel utama berwarna putih bersih (`#FFFFFF`).
  static const Color surface = Color(0xFFFFFFFF);

  /// Permukaan aksen lime lembut untuk kartu sorotan (`#F4F8E4`).
  static const Color limeMist = Color(0xFFF4F8E4);

  /// Permukaan aksen sage mint lembut untuk penanda status (`#E5F4EC`).
  static const Color softMint = Color(0xFFE5F4EC);

  /// Aksen lime segar untuk sorotan sekunder (`#D4E7A4`).
  static const Color freshLime = Color(0xFFD4E7A4);

  /// Aksen mint terang untuk elemen interaktif sekunder (`#9CE0AC`).
  static const Color lightMintCta = Color(0xFF9CE0AC);

  /// Warna aksen utama bernuansa mint segar (`#2F9B76`).
  static const Color freshMint = Color(0xFF2F9B76);

  /// Warna hijau botanikal pekat untuk badge dan aksen gelap (`#24543D`).
  static const Color botanicalDepth = Color(0xFF24543D);

  /// Warna utama tombol dan penanda aksi primer (`#1E624B`).
  static const Color primaryGreen = Color(0xFF1E624B);

  /// Warna hijau gelap untuk kondisi tekan atau akhir gradien (`#124333`).
  static const Color primaryDark = Color(0xFF124333);

  /// Warna teks utama berintesitas kontras tinggi (`#0E2920`).
  static const Color textInk = Color(0xFF0E2920);

  /// Warna teks sekunder untuk keterangan pendukung (`#466057`).
  static const Color textMuted = Color(0xFF466057);

  /// Warna garis tepi tipis pada kartu dan pemisah bagian (`#E2ECE5`).
  static const Color borderSubtle = Color(0xFFE2ECE5);

  /// Warna garis tepi tegas untuk kolom masukan atau fokus aktif (`#CFE2D5`).
  static const Color borderStrong = Color(0xFFCFE2D5);

  /// Warna penanda peringatan yang jelas namun tetap terukur (`#B45309`).
  static const Color warning = Color(0xFFB45309);

  /// Warna penanda galat untuk kondisi kegagalan (`#B91C1C`).
  static const Color danger = Color(0xFFB91C1C);

  /// Warna aksen hijau untuk tautan tindakan dan stroke ikon sekunder (`#156348`).
  static const Color actionGreen = Color(0xFF156348);

  /// Warna pengisi duotone lembut pada ikon Flex Duo (`#D8F0D2`).
  static const Color iconTintFill = Color(0xFFD8F0D2);

  /// Warna latar tombol ikon sekunder seperti tombol edit profil (`#EFF5EE`).
  static const Color mintControlFill = Color(0xFFEFF5EE);

  /// Warna garis tepi dok navigasi bawah dan tombol kontrol lembut (`#DCE9E0`).
  static const Color navBorder = Color(0xFFDCE9E0);

  /// Warna cincin pembatas avatar pengguna (`#8CCBA7`).
  static const Color avatarRing = Color(0xFF8CCBA7);

  /// Warna awal gradien kartu dan pill navigasi aktif (`#F6F9E5`).
  static const Color softCardStart = Color(0xFFF6F9E5);

  /// Warna akhir gradien kartu dan pill navigasi aktif (`#E4F3EA`).
  static const Color softCardEnd = Color(0xFFE4F3EA);

  /// Warna garis tepi kartu preferensi bergradien lembut (`#DCE9D4`).
  static const Color softCardBorder = Color(0xFFDCE9D4);

  /// Warna garis pemisah dan tepi pill navigasi aktif (`#D5E6DB`).
  static const Color softCardDivider = Color(0xFFD5E6DB);

  /// Warna latar chip alergen dan tombol aksi destruktif (`#FEE2E2`).
  static const Color dangerSoft = Color(0xFFFEE2E2);

  /// Warna teks kontras tinggi di atas permukaan [dangerSoft] (`#991B1B`).
  static const Color dangerInk = Color(0xFF991B1B);
}
