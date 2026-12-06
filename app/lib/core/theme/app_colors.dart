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

  /// Warna wordmark Ink Green resmi untuk latar terang (`#183F35`).
  static const Color wordmarkForest = Color(0xFF183F35);

  /// Titik tengah gradien Fresh Mint pada logo resmi (`#8CCBA7`).
  static const Color freshMintMid = Color(0xFF8CCBA7);

  /// Warna puncak latar gradien layar splash (`#DFF5EA`).
  static const Color splashAirTop = Color(0xFFDFF5EA);

  /// Warna tengah latar gradien layar splash (`#F2FBF6`).
  static const Color splashAirMid = Color(0xFFF2FBF6);

  /// Warna lintasan indikator pemuatan pada layar splash (`#E3F5EB`).
  static const Color splashTrack = Color(0xFFE3F5EB);

  /// Awal gradien CTA mint terang dan pengisi bilah pemuatan (`#A8EBC8`).
  static const Color lightMintCtaStart = Color(0xFFA8EBC8);

  /// Akhir gradien CTA mint terang dan pengisi bilah pemuatan (`#7AD8AA`).
  static const Color lightMintCtaEnd = Color(0xFF7AD8AA);

  /// Awal gradien latar editorial pada layar pembuka Getting Started (`#EDF6D8`).
  static const Color heroAirStart = Color(0xFFEDF6D8);

  /// Titik tengah gradien latar editorial pada layar pembuka (`#E4F4EA`).
  static const Color heroAirMid = Color(0xFFE4F4EA);

  /// Warna garis tepi tombol mengambang pada layar Getting Started (`#DCEAE0`).
  static const Color gettingStartedCtaBorder = Color(0xFFDCEAE0);

  /// Warna kanvas lembut di balik ilustrasi editorial layar pembuka (`#EFF7EB`).
  static const Color gettingStartedCanvas = Color(0xFFEFF7EB);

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
}
