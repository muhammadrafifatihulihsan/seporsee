import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 6 variasi ilustrasi makanan bergaya flat vektor untuk kartu makanan tanpa foto.
enum FlatFoodVariant {
  /// Mangkuk nasi dengan lauk goreng & sayuran hijau.
  riceBowl('Nasi & Lauk'),

  /// Gelas minuman sehat / susu kedelai dengan sedotan & daun mint.
  beverageGlass('Minuman & Susu'),

  /// Kemasan camilan sehat & biskuit gandum oat.
  snackPack('Camilan & Kemasan'),

  /// Piring sayur, buah, dan lauk nabati (tempe/tahu).
  saladPlate('Sayur & Nabati'),

  /// Mangkuk hidangan berkuah hangat (soto/sup/bubur).
  soupBowl('Hidangan Kuah'),

  /// Piring gizi seimbang bergaya Isi Piringku.
  bentoPlate('Gizi Seimbang');

  const FlatFoodVariant(this.label);

  /// Label deskriptif berbahasa Indonesia.
  final String label;
}

/// Ilustrasi makanan vektor flat multi-variasi sebagai gambar bawaan (*default*)
/// ketika entri Beranda, Riwayat, atau Pemindaian belum/tidak memiliki foto asli.
///
/// Memilih variasi secara cerdas berdasarkan kata kunci nama makanan atau hash
/// deterministik dari [seed] agar tampilan tidak monoton.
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
      r'\b(tempe|tahu|sayur|salad|gado|pecel|buah|apel|pisang|alpukat|lalap|tumis\s+kangkung)\b',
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

  @override
  void paint(Canvas canvas, Size size) {
    final bgGradient = switch (variant) {
      FlatFoodVariant.riceBowl => const <Color>[Color(0xFFF3F8E4), Color(0xFFDCF2E5)],
      FlatFoodVariant.beverageGlass => const <Color>[Color(0xFFE5F7F0), Color(0xFFD0EEE1)],
      FlatFoodVariant.snackPack => const <Color>[Color(0xFFFAF3E1), Color(0xFFECF4D8)],
      FlatFoodVariant.saladPlate => const <Color>[Color(0xFFEAF7E3), Color(0xFFD6EEDF)],
      FlatFoodVariant.soupBowl => const <Color>[Color(0xFFFDF3E0), Color(0xFFE7F3E2)],
      FlatFoodVariant.bentoPlate => const <Color>[Color(0xFFEAF6EE), Color(0xFFE2F1D7)],
    };

    // Latar penuh gradasi lembut
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bgGradient,
        ).createShader(Offset.zero & size),
    );

    // Kanvas ilustrasi 100x100 terpusat agar proporsional di kotak maupun banner lebar
    final scale = math.min(size.width, size.height) / 100.0;
    final dx = (size.width - 100.0 * scale) / 2;
    final dy = (size.height - 100.0 * scale) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    // Lingkaran aksen latar lembut
    canvas.drawCircle(
      const Offset(50, 52),
      37,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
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

  void _paintRiceBowl(Canvas canvas) {
    // Kubah nasi putih lembut
    canvas.drawOval(
      const Rect.fromLTWH(20, 30, 60, 38),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    // Potongan ayam goreng keemasan
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(44, 34, 28, 20),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFFD98B3A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(49, 37, 14, 7),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFEBA85A),
    );
    // Tumis sayur hijau segar
    canvas.drawCircle(const Offset(33, 44), 9, Paint()..color = const Color(0xFF4BA87A));
    canvas.drawCircle(const Offset(41, 47), 7, Paint()..color = const Color(0xFF72C291));
    canvas.drawCircle(const Offset(27, 48), 5.5, Paint()..color = const Color(0xFF2F8B65));
    // Mangkuk hijau tua elegan
    final bowl = Path()
      ..moveTo(16, 52)
      ..lineTo(84, 52)
      ..cubicTo(82, 74, 68, 82, 50, 82)
      ..cubicTo(32, 82, 18, 74, 16, 52)
      ..close();
    canvas.drawPath(bowl, Paint()..color = const Color(0xFF265A44));
    // Garis aksen bibir mangkuk
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(15, 50, 70, 6), const Radius.circular(3)),
      Paint()..color = const Color(0xFF3A7B5E),
    );
    // Kaki mangkuk
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(38, 80, 24, 5), const Radius.circular(2.5)),
      Paint()..color = const Color(0xFF1B4332),
    );
  }

  void _paintBeverageGlass(Canvas canvas) {
    // Sedotan hijau diagonal
    final strawPaint = Paint()
      ..color = const Color(0xFF2F9B76)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(58, 16), const Offset(68, 22), strawPaint);
    canvas.drawLine(const Offset(58, 16), const Offset(51, 56), strawPaint);
    // Badan gelas
    final glass = Path()
      ..moveTo(31, 28)
      ..lineTo(69, 28)
      ..lineTo(63, 82)
      ..quadraticBezierTo(50, 86, 37, 82)
      ..close();
    canvas.drawPath(glass, Paint()..color = const Color(0xFFFFFFFF));
    // Isi minuman susu/kedelai lembut
    final liquid = Path()
      ..moveTo(34, 41)
      ..lineTo(66, 41)
      ..lineTo(61, 79)
      ..quadraticBezierTo(50, 82, 39, 79)
      ..close();
    canvas.drawPath(liquid, Paint()..color = const Color(0xFFEFF5D4));
    // Pita label mint pada gelas
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(36, 54, 28, 13), const Radius.circular(6)),
      Paint()..color = const Color(0xFF8CCBA7),
    );
    // Outline gelas tipis
    canvas.drawPath(
      glass,
      Paint()
        ..color = const Color(0xFF2F9B76)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    // Daun mint hiasan
    final leaf = Path()
      ..moveTo(31, 34)
      ..quadraticBezierTo(20, 22, 34, 18)
      ..quadraticBezierTo(40, 28, 31, 34);
    canvas.drawPath(leaf, Paint()..color = const Color(0xFF45A87E));
  }

  void _paintSnackPack(Canvas canvas) {
    // Kantong kemasan camilan sehat
    final pack = RRect.fromRectAndRadius(
      const Rect.fromLTWH(24, 20, 44, 60),
      const Radius.circular(10),
    );
    canvas.drawRRect(pack, Paint()..color = const Color(0xFF2E6B50));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(28, 30, 36, 26), const Radius.circular(7)),
      Paint()..color = const Color(0xFFFDFBF4),
    );
    // Garis label gizi pada kemasan
    final linePaint = Paint()
      ..color = const Color(0xFF8CCBA7)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(34, 38), const Offset(58, 38), linePaint);
    canvas.drawLine(const Offset(34, 45), const Offset(52, 45), linePaint);
    canvas.drawLine(const Offset(34, 51), const Offset(48, 51), linePaint);
    // Biskuit gandum oat bundar di kanan bawah
    canvas.drawCircle(const Offset(68, 67), 16, Paint()..color = const Color(0xFFD99B4E));
    canvas.drawCircle(const Offset(68, 67), 13, Paint()..color = const Color(0xFFE8B46A));
    // Titik oat
    final dotPaint = Paint()..color = const Color(0xFF9E662B);
    canvas.drawCircle(const Offset(63, 63), 1.8, dotPaint);
    canvas.drawCircle(const Offset(73, 64), 1.8, dotPaint);
    canvas.drawCircle(const Offset(67, 72), 1.8, dotPaint);
    canvas.drawCircle(const Offset(72, 71), 1.4, dotPaint);
  }

  void _paintSaladPlate(Canvas canvas) {
    // Piring keramik putih & bingkai mint
    canvas.drawCircle(const Offset(50, 52), 34, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(
      const Offset(50, 52),
      34,
      Paint()
        ..color = const Color(0xFFB7DEC8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    // Daun sayur segar
    canvas.drawCircle(const Offset(39, 48), 14, Paint()..color = const Color(0xFF53B282));
    canvas.drawCircle(const Offset(58, 44), 13, Paint()..color = const Color(0xFF7FD09B));
    canvas.drawCircle(const Offset(51, 61), 13, Paint()..color = const Color(0xFF39936B));
    // Kubus tempe/tahu goreng keemasan
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(34, 47, 16, 13), const Radius.circular(4)),
      Paint()..color = const Color(0xFFE09F4C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(51, 41, 15, 13), const Radius.circular(4)),
      Paint()..color = const Color(0xFFEDBA72),
    );
    // Tomat ceri
    canvas.drawCircle(const Offset(61, 60), 5.5, Paint()..color = const Color(0xFFE06455));
    canvas.drawCircle(const Offset(42, 36), 4.5, Paint()..color = const Color(0xFFE06455));
  }

  void _paintSoupBowl(Canvas canvas) {
    // Garis uap hangat
    final steamPaint = Paint()
      ..color = const Color(0xFF8CCBA7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (final x in const <double>[38, 50, 62]) {
      final steam = Path()
        ..moveTo(x, 34)
        ..quadraticBezierTo(x - 3, 27, x, 21);
      canvas.drawPath(steam, steamPaint);
    }
    // Kuah kuning hangat di permukaan mangkuk
    canvas.drawOval(
      const Rect.fromLTWH(18, 40, 64, 20),
      Paint()..color = const Color(0xFFF3C766),
    );
    // Irisan daun bawang & wortel
    canvas.drawCircle(const Offset(40, 48), 4.5, Paint()..color = const Color(0xFF3F9E74));
    canvas.drawCircle(const Offset(54, 46), 4, Paint()..color = const Color(0xFFE47B46));
    canvas.drawCircle(const Offset(62, 50), 3.5, Paint()..color = const Color(0xFF66C191));
    // Mangkuk sup
    final bowl = Path()
      ..moveTo(16, 48)
      ..lineTo(84, 48)
      ..cubicTo(82, 74, 68, 83, 50, 83)
      ..cubicTo(32, 83, 18, 74, 16, 48)
      ..close();
    canvas.drawPath(bowl, Paint()..color = const Color(0xFF2F8461));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(38, 81, 24, 5), const Radius.circular(2.5)),
      Paint()..color = const Color(0xFF1E563F),
    );
  }

  void _paintBentoPlate(Canvas canvas) {
    // Piring Isi Piringku bundar
    canvas.drawCircle(const Offset(50, 52), 34, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(
      const Offset(50, 52),
      34,
      Paint()
        ..color = const Color(0xFF8CCBA7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    // Sekat tipis piring
    final div = Paint()
      ..color = const Color(0xFFDCEBE2)
      ..strokeWidth = 2;
    canvas.drawLine(const Offset(50, 22), const Offset(50, 82), div);
    canvas.drawLine(const Offset(20, 52), const Offset(80, 52), div);
    // 4 kuadran gizi seimbang (karbo, lauk, sayur, buah)
    canvas.drawCircle(const Offset(36, 39), 10, Paint()..color = const Color(0xFFF3EBD3));
    canvas.drawCircle(const Offset(64, 39), 10, Paint()..color = const Color(0xFFE39E52));
    canvas.drawCircle(const Offset(36, 65), 10, Paint()..color = const Color(0xFF53B282));
    canvas.drawCircle(const Offset(64, 65), 9, Paint()..color = const Color(0xFFE57463));
  }

  @override
  bool shouldRepaint(covariant _FlatFoodPainter oldDelegate) => oldDelegate.variant != variant;
}
