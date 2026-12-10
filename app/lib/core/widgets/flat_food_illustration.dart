import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 6 variasi ilustrasi makanan bergaya *clean flat-editorial* selaras palet
/// Warm Lime–Mint seporsee untuk kartu makanan tanpa foto asli.
enum FlatFoodVariant {
  /// Mangkuk nasi hangat dengan lauk panggang/goreng & sayuran hijau.
  riceBowl('Nasi & Lauk'),

  /// Gelas minuman sehat / susu nabati dengan sedotan & daun mint.
  beverageGlass('Minuman & Susu'),

  /// Kemasan camilan sehat berlabel gizi & biskuit gandum oat.
  snackPack('Camilan & Kemasan'),

  /// Piring sayur segar, tempe/tahu keemasan, dan tomat ceri.
  saladPlate('Sayur & Nabati'),

  /// Mangkuk hidangan berkuah hangat (soto/sup/bubur) & telur rebus.
  soupBowl('Hidangan Kuah'),

  /// Piring gizi seimbang bergaya Isi Piringku 4 kuadran.
  bentoPlate('Gizi Seimbang');

  const FlatFoodVariant(this.label);

  /// Label deskriptif berbahasa Indonesia.
  final String label;
}

/// Ilustrasi makanan vektor bergaya *clean flat-editorial* multi-variasi sebagai
/// gambar bawaan (*default*) ketika entri Beranda, Riwayat, atau Pemindaian
/// belum/tidak memiliki foto asli.
///
/// Memilih variasi secara cerdas berdasarkan kata kunci nama makanan atau hash
/// deterministik dari [seed] agar tampilan tetap harmonis dan tidak monoton.
final class FlatFoodIllustration extends StatelessWidget {
  /// Membuat [FlatFoodIllustration] dengan ukuran [size] (atau [width]/[height] kustom).
  const FlatFoodIllustration({
    super.key,
    required this.title,
    this.seed,
    this.variant,
    this.size = 56,
    this.width,
    this.height,
    this.borderRadius = 14,
  });

  /// Judul makanan untuk pencocokan kategori ilustrasi otomatis.
  final String title;

  /// Kunci deterministik opsional bila kata kunci judul belum spesifik.
  final String? seed;

  /// Paksa variasi ilustrasi tertentu bila diinginkan.
  final FlatFoodVariant? variant;

  /// Ukuran sisi persegi default.
  final double size;

  /// Lebar kustom (menimpa [size] jika diisi).
  final double? width;

  /// Tinggi kustom (menimpa [size] jika diisi).
  final double? height;

  /// Radius sudut pembungkus ilustrasi.
  final double borderRadius;

  /// Menentukan variasi ilustrasi terbaik berdasarkan kata kunci [title] atau hash [seed].
  static FlatFoodVariant resolveVariant({required String title, String? seed}) {
    final lower = title.trim().toLowerCase();
    if (RegExp(
      r'\b(susu|kopi|teh|jus|kedelai|minum|yogurt|smoothie|es|latte|matcha)\b',
    ).hasMatch(lower)) {
      return FlatFoodVariant.beverageGlass;
    }
    if (RegExp(
      r'\b(biskuit|oat|roti|camilan|snack|kue|keripik|granola|sereal|cokelat|kemasan|wafer)\b',
    ).hasMatch(lower)) {
      return FlatFoodVariant.snackPack;
    }
    if (RegExp(
      r'\b(sup|soto|kuah|bubur|rawon|bakso|mie|ramen|sayur\s+asem|lodeh)\b',
    ).hasMatch(lower)) {
      return FlatFoodVariant.soupBowl;
    }
    if (RegExp(
      r'\b(tempe|tahu|sayur|salad|gado|pecel|buah|apel|pisang|pepaya|alpukat|lalap|capcay|tumis\s+kangkung)\b',
    ).hasMatch(lower)) {
      return FlatFoodVariant.saladPlate;
    }
    if (RegExp(
      r'\b(nasi|ayam|ikan|daging|telur|rendang|sate|bebek|udang|goreng|bakar|geprek)\b',
    ).hasMatch(lower)) {
      return FlatFoodVariant.riceBowl;
    }

    final key = (seed ?? title).trim().toLowerCase();
    var hash = 2166136261;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return FlatFoodVariant.values[hash % FlatFoodVariant.values.length];
  }

  @override
  Widget build(BuildContext context) {
    final resolved = variant ?? resolveVariant(title: title, seed: seed);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width ?? size,
        height: height ?? size,
        child: CustomPaint(
          painter: _FlatFoodPainter(variant: resolved),
        ),
      ),
    );
  }
}

final class _FlatFoodPainter extends CustomPainter {
  const _FlatFoodPainter({required this.variant});

  final FlatFoodVariant variant;

  static const Color _ink = Color(0xFF183F35);
  static const Color _forest = Color(0xFF24543D);
  static const Color _emerald = Color(0xFF2F9B76);
  static const Color _sage = Color(0xFF7EC49E);
  static const Color _freshLeaf = Color(0xFF4BAA7C);
  static const Color _warmCream = Color(0xFFFFFDF7);
  static const Color _golden = Color(0xFFE09F4B);
  static const Color _goldenLight = Color(0xFFF3C677);
  static const Color _coral = Color(0xFFD96A58);

  Paint _stroke({Color color = _ink, double width = 2.1}) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    // Latar studio pastel botanis yang lembut & seragam dengan tema Warm Lime–Mint
    final bgColors = switch (variant) {
      FlatFoodVariant.riceBowl => const <Color>[Color(0xFFF4F8E6), Color(0xFFE2F2E8)],
      FlatFoodVariant.beverageGlass => const <Color>[Color(0xFFEAF7F1), Color(0xFFD9EFE4)],
      FlatFoodVariant.snackPack => const <Color>[Color(0xFFF8F5E6), Color(0xFFEAF3DF)],
      FlatFoodVariant.saladPlate => const <Color>[Color(0xFFEDF7E7), Color(0xFFDDF0E4)],
      FlatFoodVariant.soupBowl => const <Color>[Color(0xFFF9F4E4), Color(0xFFE6F2E6)],
      FlatFoodVariant.bentoPlate => const <Color>[Color(0xFFEFF7EC), Color(0xFFDFEFE4)],
    };

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bgColors,
        ).createShader(Offset.zero & size),
    );

    // Kanvas ilustrasi 100x100 terpusat agar tajam di thumbnail 56dp maupun banner lebar
    final scale = math.min(size.width, size.height) / 100.0;
    final dx = (size.width - 100.0 * scale) / 2;
    final dy = (size.height - 100.0 * scale) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    // Halo studio bersih tanpa noise
    canvas.drawCircle(
      const Offset(50, 50),
      39,
      Paint()..color = Colors.white.withValues(alpha: 0.62),
    );
    canvas.drawCircle(
      const Offset(50, 50),
      39,
      Paint()
        ..color = const Color(0xFFCDE3D5).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    switch (variant) {
      case FlatFoodVariant.riceBowl:
        _paintRiceBowl(canvas);
      case FlatFoodVariant.beverageGlass:
        _paintBeverageGlass(canvas);
      case FlatFoodVariant.snackPack:
        _paintSnackPack(canvas);
      case FlatFoodVariant.saladPlate:
        _paintSaladPlate(canvas);
      case FlatFoodVariant.soupBowl:
        _paintSoupBowl(canvas);
      case FlatFoodVariant.bentoPlate:
        _paintBentoPlate(canvas);
    }

    canvas.restore();
  }

  /// 1. Mangkuk nasi putih, lauk panggang keemasan, dan daun bok choy bersih.
  void _paintRiceBowl(Canvas canvas) {
    // Bayangan alas lembut
    canvas.drawOval(
      const Rect.fromLTWH(28, 78, 44, 7),
      Paint()..color = _forest.withValues(alpha: 0.12),
    );

    // Kubah nasi lembut
    final ricePath = Path()
      ..moveTo(22, 52)
      ..cubicTo(23, 31, 35, 25, 50, 25)
      ..cubicTo(65, 25, 77, 31, 78, 52)
      ..close();
    canvas.drawPath(ricePath, Paint()..color = _warmCream);
    canvas.drawPath(ricePath, _stroke(width: 2.0));

    // Butir aksen wijen / tekstur nasi minimalis
    final grainPaint = Paint()..color = const Color(0xFFB5CDBF);
    canvas.drawCircle(const Offset(43, 33), 1.4, grainPaint);
    canvas.drawCircle(const Offset(50, 31), 1.4, grainPaint);
    canvas.drawCircle(const Offset(56, 35), 1.4, grainPaint);

    // Daun sayur hijau (bok choy/tumis) di kiri mangkuk
    final leafBack = Path()
      ..moveTo(26, 51)
      ..quadraticBezierTo(20, 36, 33, 34)
      ..quadraticBezierTo(41, 37, 42, 51)
      ..close();
    canvas.drawPath(leafBack, Paint()..color = _freshLeaf);
    canvas.drawPath(leafBack, _stroke(width: 1.9));
    canvas.drawLine(
      const Offset(33, 38),
      const Offset(34, 49),
      _stroke(color: const Color(0xFFD8F3DC), width: 1.5),
    );

    // Lauk ayam/tempe panggang keemasan di kanan mangkuk
    final proteinRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(44, 37, 29, 17),
      const Radius.circular(8.5),
    );
    canvas.drawRRect(proteinRect, Paint()..color = _golden);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(48, 39.5, 16, 5),
        const Radius.circular(3),
      ),
      Paint()..color = _goldenLight,
    );
    canvas.drawRRect(proteinRect, _stroke(width: 1.9));

    // Badan mangkuk keramik emerald bersih
    final bowlPath = Path()
      ..moveTo(18, 51)
      ..lineTo(82, 51)
      ..cubicTo(81, 69, 68, 78, 50, 78)
      ..cubicTo(32, 78, 19, 69, 18, 51)
      ..close();
    canvas.drawPath(bowlPath, Paint()..color = _forest);

    // Pita hias sage lembut pada mangkuk
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(25, 58, 50, 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = _sage.withValues(alpha: 0.45),
    );
    canvas.drawPath(bowlPath, _stroke(width: 2.1));

    // Bibir atas mangkuk
    final rim = RRect.fromRectAndRadius(
      const Rect.fromLTWH(16, 48.5, 68, 5),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(rim, Paint()..color = _emerald);
    canvas.drawRRect(rim, _stroke(width: 1.9));

    // Kaki mangkuk
    final foot = RRect.fromRectAndRadius(
      const Rect.fromLTWH(38, 76.5, 24, 4.5),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(foot, Paint()..color = _ink);
  }

  /// 2. Gelas minuman sehat / susu nabati studio dengan sedotan & daun mint.
  void _paintBeverageGlass(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTWH(32, 79, 36, 6),
      Paint()..color = _forest.withValues(alpha: 0.12),
    );

    // Sedotan melengkung minimalis
    final straw = Path()
      ..moveTo(52, 58)
      ..lineTo(59, 21)
      ..quadraticBezierTo(60, 17, 65, 18)
      ..lineTo(71, 20);
    canvas.drawPath(straw, _stroke(color: _emerald, width: 4.4));
    canvas.drawPath(straw, _stroke(color: _ink, width: 1.4));

    // Daun mint lembut di sisi kiri atas gelas
    final leaf = Path()
      ..moveTo(33, 33)
      ..quadraticBezierTo(21, 25, 28, 18)
      ..quadraticBezierTo(39, 19, 36, 33)
      ..close();
    canvas.drawPath(leaf, Paint()..color = _freshLeaf);
    canvas.drawPath(leaf, _stroke(width: 1.8));

    // Badan gelas kaca
    final glass = Path()
      ..moveTo(31, 30)
      ..lineTo(69, 30)
      ..lineTo(63, 77)
      ..quadraticBezierTo(50, 81, 37, 77)
      ..close();
    canvas.drawPath(glass, Paint()..color = _warmCream);

    // Isi susu/minuman lembut
    final liquid = Path()
      ..moveTo(33.2, 42)
      ..quadraticBezierTo(42, 39.5, 50, 42)
      ..quadraticBezierTo(58, 44.5, 66.8, 42)
      ..lineTo(61.5, 75.5)
      ..quadraticBezierTo(50, 78.8, 38.5, 75.5)
      ..close();
    canvas.drawPath(liquid, Paint()..color = const Color(0xFFEAF4CF));

    // Pita label modern pada gelas
    final band = RRect.fromRectAndRadius(
      const Rect.fromLTWH(37, 52, 26, 14),
      const Radius.circular(7),
    );
    canvas.drawRRect(band, Paint()..color = _sage);
    canvas.drawLine(
      const Offset(43, 59),
      const Offset(57, 59),
      _stroke(color: _warmCream, width: 2.2),
    );

    // Kilau vertikal tipis di kaca kiri
    canvas.drawLine(
      const Offset(36, 36),
      const Offset(39.5, 68),
      _stroke(color: Colors.white.withValues(alpha: 0.85), width: 2.2),
    );

    canvas.drawPath(glass, _stroke(width: 2.1));
    canvas.drawLine(const Offset(30, 30), const Offset(70, 30), _stroke(width: 2.2));
  }

  /// 3. Kemasan stand-up pouch sehat berlabel gizi + keping oat keemasan.
  void _paintSnackPack(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTWH(23, 77, 54, 7),
      Paint()..color = _forest.withValues(alpha: 0.12),
    );

    // Pouch berdiri (mirip visual kemasan modern di Desain 16)
    final pouch = Path()
      ..moveTo(27, 22)
      ..lineTo(65, 22)
      ..lineTo(68, 76)
      ..quadraticBezierTo(46, 80, 24, 76)
      ..close();
    canvas.drawPath(pouch, Paint()..color = _forest);

    // Segel atas pouch
    final topSeal = RRect.fromRectAndRadius(
      const Rect.fromLTWH(26, 20, 40, 8),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(topSeal, Paint()..color = _emerald);
    canvas.drawRRect(topSeal, _stroke(width: 1.9));
    canvas.drawPath(pouch, _stroke(width: 2.1));

    // Kartu label gizi putih di depan pouch
    final labelCard = RRect.fromRectAndRadius(
      const Rect.fromLTWH(31, 33, 30, 29),
      const Radius.circular(6),
    );
    canvas.drawRRect(labelCard, Paint()..color = _warmCream);
    canvas.drawRRect(labelCard, _stroke(color: _sage, width: 1.4));

    // Baris nilai gizi minimalis
    canvas.drawLine(
      const Offset(35, 40),
      const Offset(57, 40),
      _stroke(color: _ink, width: 2.2),
    );
    canvas.drawLine(
      const Offset(35, 46.5),
      const Offset(52, 46.5),
      _stroke(color: _emerald, width: 2.0),
    );
    canvas.drawLine(
      const Offset(35, 52.5),
      const Offset(49, 52.5),
      _stroke(color: _sage, width: 2.0),
    );

    // Biskuit gandum oat bundar di kanan bawah
    canvas.drawCircle(const Offset(68, 66), 14.5, Paint()..color = _golden);
    canvas.drawCircle(const Offset(68, 66), 11, Paint()..color = _goldenLight);
    canvas.drawCircle(const Offset(68, 66), 14.5, _stroke(width: 2.0));

    final oatDot = Paint()..color = _ink.withValues(alpha: 0.65);
    canvas.drawCircle(const Offset(64, 62.5), 1.5, oatDot);
    canvas.drawCircle(const Offset(72, 64), 1.5, oatDot);
    canvas.drawCircle(const Offset(67, 70.5), 1.5, oatDot);
  }

  /// 4. Piring overhead sayur segar, 2 potong tempe keemasan & tomat ceri.
  void _paintSaladPlate(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTWH(20, 77, 60, 7),
      Paint()..color = _forest.withValues(alpha: 0.11),
    );

    // Piring keramik bersih
    canvas.drawCircle(const Offset(50, 50), 31, Paint()..color = _warmCream);
    canvas.drawCircle(
      const Offset(50, 50),
      25,
      Paint()
        ..color = const Color(0xFFE7F2EC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(const Offset(50, 50), 31, _stroke(width: 2.1));

    // Dua daun hijau terstruktur di sisi kiri
    final leaf1 = Path()
      ..moveTo(28, 56)
      ..cubicTo(25, 38, 38, 29, 48, 37)
      ..cubicTo(50, 49, 40, 61, 28, 56)
      ..close();
    canvas.drawPath(leaf1, Paint()..color = _freshLeaf);
    canvas.drawPath(leaf1, _stroke(width: 1.8));
    canvas.drawLine(
      const Offset(34, 51),
      const Offset(43, 41),
      _stroke(color: const Color(0xFFD9F4DE), width: 1.5),
    );

    final leaf2 = Path()
      ..moveTo(41, 68)
      ..cubicTo(38, 56, 52, 50, 63, 59)
      ..cubicTo(61, 70, 48, 74, 41, 68)
      ..close();
    canvas.drawPath(leaf2, Paint()..color = _sage);
    canvas.drawPath(leaf2, _stroke(width: 1.8));

    // Dua potong tempe/tahu goreng rapi (seperti desain 02 & 16)
    final tempe1 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(45, 34, 24, 12),
      const Radius.circular(4.5),
    );
    canvas.drawRRect(tempe1, Paint()..color = _golden);
    canvas.drawRRect(tempe1, _stroke(width: 1.8));

    final tempe2 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(48, 48, 23, 12),
      const Radius.circular(4.5),
    );
    canvas.drawRRect(tempe2, Paint()..color = _goldenLight);
    canvas.drawRRect(tempe2, _stroke(width: 1.8));

    // Aksen tomat ceri segar
    canvas.drawCircle(const Offset(35, 62), 5.2, Paint()..color = _coral);
    canvas.drawCircle(const Offset(35, 62), 5.2, _stroke(width: 1.7));
    canvas.drawCircle(const Offset(33.5, 60.5), 1.3, Paint()..color = Colors.white);
  }

  /// 5. Mangkuk hidangan berkuah hangat (soto/sup/bubur) dengan uap tipis.
  void _paintSoupBowl(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTWH(28, 78, 44, 7),
      Paint()..color = _forest.withValues(alpha: 0.12),
    );

    // Dua garis uap halus
    for (final x in const <double>[42, 58]) {
      final steam = Path()
        ..moveTo(x, 34)
        ..quadraticBezierTo(x - 3.5, 27, x, 21);
      canvas.drawPath(steam, _stroke(color: _sage, width: 2.2));
    }

    // Permukaan kuah kuning hangat
    final brothRect = const Rect.fromLTWH(20, 40, 60, 17);
    canvas.drawOval(brothRect, Paint()..color = _goldenLight);
    canvas.drawOval(brothRect, _stroke(width: 1.9));

    // Potongan telur rebus & daun bawang
    canvas.drawOval(
      const Rect.fromLTWH(34, 43, 16, 10),
      Paint()..color = _warmCream,
    );
    canvas.drawCircle(const Offset(42, 48), 3.3, Paint()..color = _golden);
    canvas.drawCircle(const Offset(58, 47), 3.2, Paint()..color = _freshLeaf);
    canvas.drawCircle(const Offset(65, 49.5), 2.5, Paint()..color = _coral);

    // Mangkuk keramik hijau
    final bowl = Path()
      ..moveTo(19, 49)
      ..lineTo(81, 49)
      ..cubicTo(80, 69, 67, 78, 50, 78)
      ..cubicTo(33, 78, 20, 69, 19, 49)
      ..close();
    canvas.drawPath(bowl, Paint()..color = _emerald);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 57, 44, 4.5),
        const Radius.circular(2.2),
      ),
      Paint()..color = _warmCream.withValues(alpha: 0.35),
    );
    canvas.drawPath(bowl, _stroke(width: 2.1));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38, 76.5, 24, 4.5),
        const Radius.circular(2.2),
      ),
      Paint()..color = _ink,
    );
  }

  /// 6. Piring gizi seimbang (Isi Piringku) 4 kuadran bersih & modern.
  void _paintBentoPlate(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTWH(20, 77, 60, 7),
      Paint()..color = _forest.withValues(alpha: 0.11),
    );

    canvas.drawCircle(const Offset(50, 50), 31, Paint()..color = _warmCream);
    canvas.drawCircle(const Offset(50, 50), 31, _stroke(width: 2.1));

    // Sekat halus Isi Piringku
    final div = _stroke(color: const Color(0xFFC5DDD0), width: 1.6);
    canvas.drawLine(const Offset(50, 23), const Offset(50, 77), div);
    canvas.drawLine(const Offset(23, 50), const Offset(77, 50), div);

    // Kuadran kiri atas: karbohidrat (nasi)
    canvas.drawCircle(const Offset(37, 38), 8.5, Paint()..color = const Color(0xFFF3ECD6));
    canvas.drawCircle(const Offset(37, 38), 8.5, _stroke(width: 1.6));

    // Kuadran kanan atas: lauk protein
    final lauk = RRect.fromRectAndRadius(
      const Rect.fromLTWH(55, 32, 14, 12),
      const Radius.circular(5),
    );
    canvas.drawRRect(lauk, Paint()..color = _golden);
    canvas.drawRRect(lauk, _stroke(width: 1.6));

    // Kuadran kiri bawah: sayuran hijau
    canvas.drawCircle(const Offset(37, 62), 8.5, Paint()..color = _freshLeaf);
    canvas.drawCircle(const Offset(37, 62), 8.5, _stroke(width: 1.6));

    // Kuadran kanan bawah: buah segar
    canvas.drawCircle(const Offset(62, 62), 7.5, Paint()..color = _coral);
    canvas.drawCircle(const Offset(62, 62), 7.5, _stroke(width: 1.6));
  }

  @override
  bool shouldRepaint(covariant _FlatFoodPainter oldDelegate) => oldDelegate.variant != variant;
}
