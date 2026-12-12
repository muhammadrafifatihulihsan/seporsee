import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Gaya rambut dan aksesori untuk koleksi karakter ilustrasi flat seporsee.
enum _CharacterHairStyle {
  shortWave,
  hijab,
  sidePartGlasses,
  sleekBob,
  curlyAfro,
  topBun,
  botanicalCap,
  softBraids,
}

final class _FlatCharacterSpec {
  const _FlatCharacterSpec({
    required this.name,
    required this.backgroundColor,
    required this.accentOrbColor,
    required this.skinColor,
    required this.skinShadowColor,
    required this.hairColor,
    required this.shirtColor,
    required this.shirtAccentColor,
    required this.hairStyle,
  });

  final String name;
  final Color backgroundColor;
  final Color accentOrbColor;
  final Color skinColor;
  final Color skinShadowColor;
  final Color hairColor;
  final Color shirtColor;
  final Color shirtAccentColor;
  final _CharacterHairStyle hairStyle;
}

/// Avatar karakter ilustrasi datar (*flat editorial*) yang selaras dengan palet
/// botanis Warm Lime-Mint milik seporsee.
///
/// Secara bawaan memilih karakter secara deterministik berdasarkan [seed] akun
/// atau indeks kustom [characterIndex], sehingga setiap pengguna langsung
/// mendapatkan karakter unik tanpa perlu mengunggah foto.
final class FlatCharacterAvatar extends StatelessWidget {
  /// Membuat [FlatCharacterAvatar] berukuran [size].
  const FlatCharacterAvatar({
    super.key,
    required this.seed,
    this.size = 58,
    this.characterIndex,
    this.showBorderRing = true,
  });

  /// Jumlah variasi karakter flat yang tersedia.
  static const int characterCount = 8;

  /// Menghasilkan indeks karakter stabil (`0..7`) dari teks [seed].
  static int indexForSeed(String seed) {
    final normalized = seed.trim().toLowerCase();
    if (normalized.isEmpty) return 0;
    var hash = 2166136261;
    for (final codeUnit in normalized.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash % characterCount;
  }

  /// Nama tampilan ramah untuk variasi karakter pada indeks [index].
  static String nameForIndex(int index) {
    return _characters[index.abs() % characterCount].name;
  }

  /// Nilai awal deterministik (biasanya ID akun, email, atau nama tampilan).
  final String seed;

  /// Diameter avatar dalam logical pixels.
  final double size;

  /// Indeks karakter eksplisit (`0..7`) bila pengguna mengacak avatarnya.
  final int? characterIndex;

  /// Apakah menampilkan cincin pembatas sage mint di sekeliling avatar.
  final bool showBorderRing;

  static const List<_FlatCharacterSpec> _characters = <_FlatCharacterSpec>[
    _FlatCharacterSpec(
      name: 'Botanis Muda',
      backgroundColor: Color(0xFFE5F4EC),
      accentOrbColor: Color(0xFFD4E7A4),
      skinColor: Color(0xFFD99B6C),
      skinShadowColor: Color(0xFFC48456),
      hairColor: Color(0xFF142E24),
      shirtColor: Color(0xFF2F9B76),
      shirtAccentColor: Color(0xFF8CCBA7),
      hairStyle: _CharacterHairStyle.shortWave,
    ),
    _FlatCharacterSpec(
      name: 'Hijab Mint',
      backgroundColor: Color(0xFFF4F8E4),
      accentOrbColor: Color(0xFF9CE0AC),
      skinColor: Color(0xFFE5B28A),
      skinShadowColor: Color(0xFFCE9A73),
      hairColor: Color(0xFF1E624B),
      shirtColor: Color(0xFF8CCBA7),
      shirtAccentColor: Color(0xFFE5F4EC),
      hairStyle: _CharacterHairStyle.hijab,
    ),
    _FlatCharacterSpec(
      name: 'Kacamata Bulat',
      backgroundColor: Color(0xFFFEF5E4),
      accentOrbColor: Color(0xFFD4E7A4),
      skinColor: Color(0xFFE8BA95),
      skinShadowColor: Color(0xFFD2A17B),
      hairColor: Color(0xFF1A2F27),
      shirtColor: Color(0xFFD98A3C),
      shirtAccentColor: Color(0xFFF6D49A),
      hairStyle: _CharacterHairStyle.sidePartGlasses,
    ),
    _FlatCharacterSpec(
      name: 'Bob Ceria',
      backgroundColor: Color(0xFFFBECE8),
      accentOrbColor: Color(0xFFF3C4B8),
      skinColor: Color(0xFFF0C4A0),
      skinShadowColor: Color(0xFFD9AA86),
      hairColor: Color(0xFF23322D),
      shirtColor: Color(0xFFC96A54),
      shirtAccentColor: Color(0xFFF5D5CB),
      hairStyle: _CharacterHairStyle.sleekBob,
    ),
    _FlatCharacterSpec(
      name: 'Keriting Alami',
      backgroundColor: Color(0xFFE4F3EA),
      accentOrbColor: Color(0xFFB5E3C8),
      skinColor: Color(0xFFB8784E),
      skinShadowColor: Color(0xFFA0643D),
      hairColor: Color(0xFF16251F),
      shirtColor: Color(0xFF24543D),
      shirtAccentColor: Color(0xFFD4E7A4),
      hairStyle: _CharacterHairStyle.curlyAfro,
    ),
    _FlatCharacterSpec(
      name: 'Sanggul Santai',
      backgroundColor: Color(0xFFE7F2F6),
      accentOrbColor: Color(0xFFC2E1EA),
      skinColor: Color(0xFFDFAA82),
      skinShadowColor: Color(0xFFC9936B),
      hairColor: Color(0xFF1C2D27),
      shirtColor: Color(0xFF3A7D8C),
      shirtAccentColor: Color(0xFFC5E4EC),
      hairStyle: _CharacterHairStyle.topBun,
    ),
    _FlatCharacterSpec(
      name: 'Topi Botanis',
      backgroundColor: Color(0xFFF2F7DE),
      accentOrbColor: Color(0xFFD4E7A4),
      skinColor: Color(0xFFD49669),
      skinShadowColor: Color(0xFFBC7F53),
      hairColor: Color(0xFF124333),
      shirtColor: Color(0xFF458062),
      shirtAccentColor: Color(0xFFF6F9E5),
      hairStyle: _CharacterHairStyle.botanicalCap,
    ),
    _FlatCharacterSpec(
      name: 'Kepang Hangat',
      backgroundColor: Color(0xFFEEEBFA),
      accentOrbColor: Color(0xFFD8D0F5),
      skinColor: Color(0xFFECBFA0),
      skinShadowColor: Color(0xFFD6A686),
      hairColor: Color(0xFF282436),
      shirtColor: Color(0xFF6B62A8),
      shirtAccentColor: Color(0xFFE3DDF8),
      hairStyle: _CharacterHairStyle.softBraids,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final resolvedIndex = (characterIndex ?? indexForSeed(seed)).abs() % characterCount;
    final spec = _characters[resolvedIndex];

    final avatar = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _FlatCharacterPainter(spec: spec),
        ),
      ),
    );

    if (!showBorderRing) {
      return avatar;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.avatarRing,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: avatar,
      ),
    );
  }
}

final class _FlatCharacterPainter extends CustomPainter {
  const _FlatCharacterPainter({required this.spec});

  final _FlatCharacterSpec spec;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    // Latar pastel lembut + aksen lingkaran botanis halus
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 100, 100),
      Paint()..color = spec.backgroundColor,
    );
    canvas.drawCircle(
      const Offset(80, 22),
      26,
      Paint()..color = spec.accentOrbColor.withValues(alpha: 0.48),
    );
    canvas.drawCircle(
      const Offset(16, 84),
      22,
      Paint()..color = spec.accentOrbColor.withValues(alpha: 0.35),
    );

    // Lapisan rambut belakang (hijab, bob, afro, sanggul, kepang)
    _drawBackHair(canvas);

    // Bahu & baju flat
    final shoulders = Path()
      ..moveTo(14, 102)
      ..cubicTo(16, 78, 30, 71, 50, 71)
      ..cubicTo(70, 71, 84, 78, 86, 102)
      ..close();
    canvas.drawPath(shoulders, Paint()..color = spec.shirtColor);

    // Kerah baju sederhana
    final collar = Path()
      ..moveTo(39, 72)
      ..quadraticBezierTo(50, 82, 61, 72)
      ..lineTo(58, 85)
      ..quadraticBezierTo(50, 89, 42, 85)
      ..close();
    canvas.drawPath(collar, Paint()..color = spec.shirtAccentColor);

    // Leher
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(43, 61, 14, 15),
        const Radius.circular(6),
      ),
      Paint()..color = spec.skinShadowColor,
    );

    // Telinga (kecuali hijab)
    if (spec.hairStyle != _CharacterHairStyle.hijab) {
      final skinPaint = Paint()..color = spec.skinColor;
      canvas.drawCircle(const Offset(30.5, 48), 5.2, skinPaint);
      canvas.drawCircle(const Offset(69.5, 48), 5.2, skinPaint);
    }

    // Wajah
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(31, 27, 38, 41),
        const Radius.circular(19),
      ),
      Paint()..color = spec.skinColor,
    );

    // Rona pipi hangat halus
    final blushPaint = Paint()..color = const Color(0xFFE07A6A).withValues(alpha: 0.22);
    canvas.drawOval(const Rect.fromLTWH(35, 51, 7, 4), blushPaint);
    canvas.drawOval(const Rect.fromLTWH(58, 51, 7, 4), blushPaint);

    // Mata & alis minimalis
    final featurePaint = Paint()
      ..color = AppColors.textInk
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(42.5, 46.5), 2.2, featurePaint);
    canvas.drawCircle(const Offset(57.5, 46.5), 2.2, featurePaint);

    final browPaint = Paint()
      ..color = AppColors.textInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(39, 41.2), const Offset(45.5, 40.8), browPaint);
    canvas.drawLine(const Offset(54.5, 40.8), const Offset(61, 41.2), browPaint);

    // Senyum ramah
    final smile = Path()
      ..moveTo(45.2, 55.2)
      ..quadraticBezierTo(50, 59.4, 54.8, 55.2);
    canvas.drawPath(
      smile,
      Paint()
        ..color = AppColors.textInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round,
    );

    // Lapisan rambut depan / kacamata / topi
    _drawFrontHairAndAccessories(canvas);

    canvas.restore();
  }

  void _drawBackHair(Canvas canvas) {
    final hairPaint = Paint()..color = spec.hairColor;
    switch (spec.hairStyle) {
      case _CharacterHairStyle.hijab:
        final drape = Path()
          ..moveTo(22, 46)
          ..cubicTo(22, 22, 34, 17, 50, 17)
          ..cubicTo(66, 17, 78, 22, 78, 46)
          ..lineTo(80, 82)
          ..quadraticBezierTo(50, 90, 20, 82)
          ..close();
        canvas.drawPath(drape, hairPaint);
      case _CharacterHairStyle.sleekBob:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(25, 22, 50, 48),
            const Radius.circular(22),
          ),
          hairPaint,
        );
      case _CharacterHairStyle.curlyAfro:
        for (var i = 0; i < 8; i++) {
          final angle = (math.pi * 2 / 8) * i;
          final cx = 50 + math.cos(angle) * 19;
          final cy = 38 + math.sin(angle) * 16;
          canvas.drawCircle(Offset(cx, cy), 13.5, hairPaint);
        }
        canvas.drawCircle(const Offset(50, 36), 22, hairPaint);
      case _CharacterHairStyle.topBun:
        canvas.drawCircle(const Offset(50, 16), 11.5, hairPaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(28, 23, 44, 34),
            const Radius.circular(20),
          ),
          hairPaint,
        );
      case _CharacterHairStyle.softBraids:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(27, 23, 46, 38),
            const Radius.circular(20),
          ),
          hairPaint,
        );
        // Kepang kiri & kanan
        for (final x in <double>[28, 72]) {
          canvas.drawCircle(Offset(x, 60), 6.2, hairPaint);
          canvas.drawCircle(Offset(x, 69), 5.6, hairPaint);
          canvas.drawCircle(Offset(x, 77), 4.8, hairPaint);
        }
      case _CharacterHairStyle.shortWave:
      case _CharacterHairStyle.sidePartGlasses:
      case _CharacterHairStyle.botanicalCap:
        break;
    }
  }

  void _drawFrontHairAndAccessories(Canvas canvas) {
    final hairPaint = Paint()..color = spec.hairColor;
    switch (spec.hairStyle) {
      case _CharacterHairStyle.shortWave:
        final wave = Path()
          ..moveTo(29, 43)
          ..cubicTo(27, 24, 39, 18, 52, 19)
          ..cubicTo(65, 19, 73, 27, 71, 43)
          ..cubicTo(67, 34, 59, 31, 49, 32)
          ..cubicTo(40, 33, 34, 36, 29, 43)
          ..close();
        canvas.drawPath(wave, hairPaint);
      case _CharacterHairStyle.hijab:
        final innerFold = Path()
          ..moveTo(28, 46)
          ..cubicTo(29, 28, 39, 23, 50, 23)
          ..cubicTo(61, 23, 71, 28, 72, 46)
          ..cubicTo(67, 33, 60, 29, 50, 29)
          ..cubicTo(40, 29, 33, 33, 28, 46)
          ..close();
        canvas.drawPath(innerFold, Paint()..color = AppColors.freshMint);
      case _CharacterHairStyle.sidePartGlasses:
        final hair = Path()
          ..moveTo(29, 43)
          ..cubicTo(28, 24, 39, 19, 51, 19)
          ..cubicTo(64, 19, 72, 26, 71, 43)
          ..cubicTo(65, 34, 54, 31, 39, 34)
          ..cubicTo(34, 35, 31, 38, 29, 43)
          ..close();
        canvas.drawPath(hair, hairPaint);
        final frame = Paint()
          ..color = AppColors.textInk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawCircle(const Offset(42, 46.5), 6.2, frame);
        canvas.drawCircle(const Offset(58, 46.5), 6.2, frame);
        canvas.drawLine(const Offset(48.2, 46.5), const Offset(51.8, 46.5), frame);
      case _CharacterHairStyle.sleekBob:
        final bangs = Path()
          ..moveTo(29, 39)
          ..cubicTo(31, 24, 41, 21, 50, 21)
          ..cubicTo(59, 21, 69, 24, 71, 39)
          ..quadraticBezierTo(50, 32, 29, 39)
          ..close();
        canvas.drawPath(bangs, hairPaint);
      case _CharacterHairStyle.curlyAfro:
        final hairline = Path()
          ..moveTo(31, 36)
          ..quadraticBezierTo(41, 28, 50, 31)
          ..quadraticBezierTo(59, 28, 69, 36)
          ..quadraticBezierTo(50, 22, 31, 36)
          ..close();
        canvas.drawPath(hairline, hairPaint);
      case _CharacterHairStyle.topBun:
        final part = Path()
          ..moveTo(30, 41)
          ..cubicTo(31, 25, 42, 22, 50, 22)
          ..cubicTo(58, 22, 69, 25, 70, 41)
          ..cubicTo(62, 32, 55, 30, 50, 31)
          ..cubicTo(45, 30, 38, 32, 30, 41)
          ..close();
        canvas.drawPath(part, hairPaint);
      case _CharacterHairStyle.botanicalCap:
        final crown = Path()
          ..moveTo(28, 36)
          ..cubicTo(29, 20, 40, 16, 50, 16)
          ..cubicTo(60, 16, 71, 20, 72, 36)
          ..close();
        canvas.drawPath(crown, hairPaint);
        final brim = RRect.fromRectAndRadius(
          const Rect.fromLTWH(25, 32, 54, 6.5),
          const Radius.circular(3.5),
        );
        canvas.drawRRect(brim, Paint()..color = AppColors.freshMint);
      case _CharacterHairStyle.softBraids:
        final bangs = Path()
          ..moveTo(30, 40)
          ..cubicTo(32, 24, 42, 22, 50, 22)
          ..cubicTo(58, 22, 68, 24, 70, 40)
          ..cubicTo(60, 31, 54, 30, 50, 31)
          ..cubicTo(46, 30, 40, 31, 30, 40)
          ..close();
        canvas.drawPath(bangs, hairPaint);
        // Jepit daun mint kecil
        canvas.drawOval(
          const Rect.fromLTWH(60, 29, 7, 4),
          Paint()..color = AppColors.freshLime,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _FlatCharacterPainter oldDelegate) {
    return oldDelegate.spec != spec;
  }
}
