import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Jenis ikon vektor Flex Duo khusus layar hasil gizi dan estimasi seporsee.
enum ScanNutritionIconKind {
  /// Ikon energi (nyala api botanikal).
  energy,

  /// Ikon karbohidrat (tangkai padi/gandum).
  carbohydrate,

  /// Ikon protein (potongan telur dengan inti kuning).
  protein,

  /// Ikon lemak (tetes minyak dengan kilau dalam).
  fat,

  /// Ikon serat pangan (daun bertulang).
  fiber,

  /// Ikon natrium (botol garam dengan butiran).
  sodium,

  /// Ikon ringkasan sajian (mangkuk saji hangat).
  summary,

  /// Ikon saran makan seimbang (piring tersegmentasi Isi Piringku).
  advice,

  /// Ikon catatan perhitungan (timbangan dapur minimalis).
  calculation,

  /// Ikon peringatan alergen (perisai peringatan).
  allergen,

  /// Ikon simpan ke jurnal (penanda buku dengan tanda tambah).
  journalAdd,

  /// Ikon gula (kubus gula minimalis).
  sugar,

  /// Ikon komposisi / label kemasan (kartu daftar bahan).
  ingredients,

  /// Ikon kategori minuman (gelas minuman bertutup dengan sedotan).
  drink,

  /// Ikon kategori camilan (biskuit/kue kering minimalis).
  snack,
}

/// Ikon vektor Flex Duo bergaya duotone untuk kartu nutrisi dan bagian hasil pindai.
///
/// Menggunakan sistem goresan membulat (`strokeWidth: 1.9`) dan isian duotone lembut
/// yang konsisten dengan `SeporseeIcons` di seluruh aplikasi.
final class ScanNutritionIcon extends StatelessWidget {
  /// Membuat [ScanNutritionIcon] untuk [kind].
  const ScanNutritionIcon({
    required this.kind,
    super.key,
    this.size = 20,
    this.strokeColor = AppColors.primaryGreen,
    this.fillColor = AppColors.iconTintFill,
  });

  /// Bentuk ikon nutrisi atau bagian hasil yang digambar.
  final ScanNutritionIconKind kind;

  /// Ukuran kanvas ikon dalam logical pixels.
  final double size;

  /// Warna goresan utama ikon.
  final Color strokeColor;

  /// Warna isian duotone di balik goresan.
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ScanNutritionIconPainter(
            kind: kind,
            strokeColor: strokeColor,
            fillColor: fillColor,
          ),
        ),
      ),
    );
  }
}

final class _ScanNutritionIconPainter extends CustomPainter {
  const _ScanNutritionIconPainter({
    required this.kind,
    required this.strokeColor,
    required this.fillColor,
  });

  final ScanNutritionIconKind kind;
  final Color strokeColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 24;
    final dx = (size.width - 24 * scale) / 2;
    final dy = (size.height - 24 * scale) / 2;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dot = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.fill;

    switch (kind) {
      case ScanNutritionIconKind.energy:
        final outer = Path()
          ..moveTo(12.2, 3.2)
          ..cubicTo(15.2, 6.2, 18.2, 9.1, 18.2, 13.4)
          ..cubicTo(18.2, 17.3, 15.5, 20.4, 12, 20.4)
          ..cubicTo(8.5, 20.4, 5.8, 17.4, 5.8, 13.6)
          ..cubicTo(5.8, 11.1, 7.1, 8.9, 8.7, 7.2)
          ..cubicTo(8.9, 8.9, 9.6, 10.0, 10.6, 10.5)
          ..cubicTo(10.4, 7.7, 11.1, 5.2, 12.2, 3.2)
          ..close();
        canvas.drawPath(outer, fill);
        canvas.drawPath(outer, stroke);

        final inner = Path()
          ..moveTo(12.1, 12.2)
          ..cubicTo(13.6, 13.5, 14.3, 14.8, 14.3, 16.0)
          ..cubicTo(14.3, 17.4, 13.3, 18.3, 12.0, 18.3)
          ..cubicTo(10.7, 18.3, 9.8, 17.4, 9.8, 16.0)
          ..cubicTo(9.8, 14.7, 10.7, 13.4, 12.1, 12.2)
          ..close();
        canvas.drawPath(inner, stroke..strokeWidth = 1.55);

      case ScanNutritionIconKind.carbohydrate:
        // Tangkai padi minimalis dengan bulir pucuk dan dua pasang bulir sisi.
        final stem = Path()
          ..moveTo(6.0, 19.6)
          ..quadraticBezierTo(11.4, 14.2, 16.6, 7.6);
        final grains = <Path>[
          Path()
            ..moveTo(15.6, 8.6)
            ..quadraticBezierTo(15.4, 5.4, 18.4, 4.4)
            ..quadraticBezierTo(18.8, 7.6, 15.6, 8.6)
            ..close(),
          Path()
            ..moveTo(13.0, 11.0)
            ..quadraticBezierTo(10.2, 8.6, 11.0, 5.6)
            ..quadraticBezierTo(13.6, 6.6, 13.0, 11.0)
            ..close(),
          Path()
            ..moveTo(13.4, 11.4)
            ..quadraticBezierTo(16.4, 10.8, 18.6, 12.8)
            ..quadraticBezierTo(15.8, 14.6, 13.4, 11.4)
            ..close(),
          Path()
            ..moveTo(9.8, 14.6)
            ..quadraticBezierTo(7.0, 12.2, 7.6, 9.4)
            ..quadraticBezierTo(10.4, 10.4, 9.8, 14.6)
            ..close(),
          Path()
            ..moveTo(10.2, 15.0)
            ..quadraticBezierTo(13.2, 14.4, 15.4, 16.4)
            ..quadraticBezierTo(12.6, 18.2, 10.2, 15.0)
            ..close(),
        ];
        for (final grain in grains) {
          canvas.drawPath(grain, fill);
          canvas.drawPath(grain, stroke);
        }
        canvas.drawPath(stem, stroke);

      case ScanNutritionIconKind.protein:
        // Irisan telur bersih dengan inti kuning sebagai simbol protein pangan.
        final egg = Path()
          ..moveTo(12, 3.6)
          ..cubicTo(16.1, 3.6, 18.5, 9.3, 18.5, 13.6)
          ..cubicTo(18.5, 17.6, 15.7, 20.4, 12, 20.4)
          ..cubicTo(8.3, 20.4, 5.5, 17.6, 5.5, 13.6)
          ..cubicTo(5.5, 9.3, 7.9, 3.6, 12, 3.6)
          ..close();
        canvas.drawPath(egg, stroke);
        canvas.drawCircle(const Offset(12, 14.0), 3.4, fill);
        canvas.drawCircle(const Offset(12, 14.0), 3.4, stroke..strokeWidth = 1.75);

      case ScanNutritionIconKind.fat:
        // Tetes minyak/lemak dengan garis kilau bagian dalam.
        final drop = Path()
          ..moveTo(12, 3.5)
          ..cubicTo(12, 3.5, 18.2, 10.4, 18.2, 14.4)
          ..cubicTo(18.2, 17.9, 15.4, 20.5, 12, 20.5)
          ..cubicTo(8.6, 20.5, 5.8, 17.9, 5.8, 14.4)
          ..cubicTo(5.8, 10.4, 12, 3.5, 12, 3.5)
          ..close();
        canvas.drawPath(drop, fill);
        canvas.drawPath(drop, stroke);

        final glint = Path()
          ..moveTo(9.4, 14.6)
          ..quadraticBezierTo(9.6, 16.9, 11.7, 17.4);
        canvas.drawPath(glint, stroke..strokeWidth = 1.65);

      case ScanNutritionIconKind.fiber:
        // Daun botani bertulang untuk serat pangan.
        final leaf = Path()
          ..moveTo(19.0, 4.8)
          ..cubicTo(12.2, 4.6, 6.2, 8.2, 6.0, 15.8)
          ..cubicTo(6.0, 17.3, 6.4, 18.2, 6.4, 18.2)
          ..cubicTo(6.4, 18.2, 7.5, 18.6, 9.0, 18.6)
          ..cubicTo(16.4, 18.4, 19.4, 12.2, 19.0, 4.8)
          ..close();
        canvas.drawPath(leaf, fill);
        canvas.drawPath(leaf, stroke);

        final midrib = Path()
          ..moveTo(5.2, 19.4)
          ..quadraticBezierTo(11.0, 14.0, 16.0, 8.2);
        canvas.drawPath(midrib, stroke);
        canvas.drawLine(
          const Offset(10.8, 14.2),
          const Offset(10.3, 10.8),
          stroke..strokeWidth = 1.55,
        );
        canvas.drawLine(
          const Offset(12.5, 12.6),
          const Offset(15.6, 13.0),
          stroke..strokeWidth = 1.55,
        );

      case ScanNutritionIconKind.sodium:
        // Wadah garam minimalis dengan tiga butiran mineral di bawahnya.
        final cap = Path()
          ..moveTo(9.0, 7.4)
          ..cubicTo(9.0, 5.0, 10.3, 4.0, 12.0, 4.0)
          ..cubicTo(13.7, 4.0, 15.0, 5.0, 15.0, 7.4)
          ..close();
        final body = Path()
          ..moveTo(8.3, 7.4)
          ..lineTo(15.7, 7.4)
          ..lineTo(16.8, 15.2)
          ..quadraticBezierTo(16.9, 16.5, 15.6, 16.5)
          ..lineTo(8.4, 16.5)
          ..quadraticBezierTo(7.1, 16.5, 7.2, 15.2)
          ..close();
        canvas.drawPath(body, fill);
        canvas.drawPath(cap, stroke);
        canvas.drawPath(body, stroke);
        canvas.drawCircle(const Offset(9.5, 19.6), 1.05, dot);
        canvas.drawCircle(const Offset(12.0, 20.2), 1.05, dot);
        canvas.drawCircle(const Offset(14.5, 19.6), 1.05, dot);

      case ScanNutritionIconKind.summary:
        // Mangkuk saji hangat untuk ringkasan hidangan.
        final bowl = Path()
          ..moveTo(4.5, 11.4)
          ..lineTo(19.5, 11.4)
          ..cubicTo(19.5, 15.8, 16.3, 18.6, 12.0, 18.6)
          ..cubicTo(7.7, 18.6, 4.5, 15.8, 4.5, 11.4)
          ..close();
        canvas.drawPath(bowl, fill);
        canvas.drawPath(bowl, stroke);
        canvas.drawLine(const Offset(8.6, 19.6), const Offset(15.4, 19.6), stroke);
        // Garis uap tenang di atas mangkuk.
        final steam1 = Path()
          ..moveTo(9.4, 8.4)
          ..quadraticBezierTo(8.7, 6.8, 9.6, 5.2);
        final steam2 = Path()
          ..moveTo(14.4, 8.4)
          ..quadraticBezierTo(13.7, 6.8, 14.6, 5.2);
        canvas.drawPath(steam1, stroke..strokeWidth = 1.65);
        canvas.drawPath(steam2, stroke..strokeWidth = 1.65);

      case ScanNutritionIconKind.advice:
        // Piring seimbang tersegmentasi (inspirasi Isi Piringku).
        const center = Offset(12, 12);
        const radius = 8.4;
        // Isi separuh piring kiri sebagai porsi sayur & karbohidrat seimbang.
        final halfPlate = Path()
          ..moveTo(12, 3.6)
          ..arcTo(
            Rect.fromCircle(center: center, radius: radius),
            -math.pi / 2,
            math.pi,
            false,
          )
          ..close();
        canvas.drawPath(halfPlate, fill);
        canvas.drawCircle(center, radius, stroke);
        canvas.drawLine(const Offset(12, 3.8), const Offset(12, 20.2), stroke..strokeWidth = 1.7);
        canvas.drawLine(const Offset(12, 12), const Offset(20.2, 12), stroke..strokeWidth = 1.7);

      case ScanNutritionIconKind.calculation:
        // Timbangan porsi dapur minimalis.
        canvas.drawLine(const Offset(6.5, 5.4), const Offset(17.5, 5.4), stroke);
        canvas.drawLine(const Offset(12, 5.4), const Offset(12, 8.2), stroke);
        final body = RRect.fromRectAndRadius(
          const Rect.fromLTWH(5.2, 8.2, 13.6, 11.2),
          const Radius.circular(3.0),
        );
        canvas.drawRRect(body, fill);
        canvas.drawRRect(body, stroke);
        canvas.drawCircle(const Offset(12, 13.8), 3.3, stroke..strokeWidth = 1.65);
        canvas.drawLine(
          const Offset(12, 13.8),
          const Offset(13.9, 12.1),
          stroke..strokeWidth = 1.65,
        );

      case ScanNutritionIconKind.allergen:
        // Segitiga peringatan membulat untuk alergen terdeteksi.
        final triangle = Path()
          ..moveTo(10.8, 4.7)
          ..quadraticBezierTo(12.0, 3.0, 13.2, 4.7)
          ..lineTo(19.8, 17.5)
          ..quadraticBezierTo(20.6, 19.2, 18.7, 19.2)
          ..lineTo(5.3, 19.2)
          ..quadraticBezierTo(3.4, 19.2, 4.2, 17.5)
          ..close();
        canvas.drawPath(triangle, fill);
        canvas.drawPath(triangle, stroke);
        canvas.drawLine(const Offset(12, 9.6), const Offset(12, 13.8), stroke);
        canvas.drawCircle(const Offset(12, 16.4), 1.05, dot);

      case ScanNutritionIconKind.journalAdd:
        // Penanda jurnal dengan ikon tambah di bagian tengah.
        final bookmark = Path()
          ..moveTo(6.2, 5.4)
          ..quadraticBezierTo(6.2, 4.0, 7.6, 4.0)
          ..lineTo(16.4, 4.0)
          ..quadraticBezierTo(17.8, 4.0, 17.8, 5.4)
          ..lineTo(17.8, 19.8)
          ..lineTo(12.0, 16.4)
          ..lineTo(6.2, 19.8)
          ..close();
        canvas.drawPath(bookmark, fill);
        canvas.drawPath(bookmark, stroke);
        canvas.drawLine(const Offset(12, 8.2), const Offset(12, 13.0), stroke..strokeWidth = 1.75);
        canvas.drawLine(
          const Offset(9.6, 10.6),
          const Offset(14.4, 10.6),
          stroke..strokeWidth = 1.75,
        );

      case ScanNutritionIconKind.sugar:
        // Kubus gula isometrik minimalis untuk kandungan gula.
        final cube = Path()
          ..moveTo(12.0, 4.2)
          ..lineTo(18.6, 7.8)
          ..lineTo(18.6, 15.6)
          ..lineTo(12.0, 19.4)
          ..lineTo(5.4, 15.6)
          ..lineTo(5.4, 7.8)
          ..close();
        final topFace = Path()
          ..moveTo(12.0, 4.2)
          ..lineTo(18.6, 7.8)
          ..lineTo(12.0, 11.4)
          ..lineTo(5.4, 7.8)
          ..close();
        canvas.drawPath(topFace, fill);
        canvas.drawPath(cube, stroke);
        canvas.drawLine(
          const Offset(5.4, 7.8),
          const Offset(12.0, 11.4),
          stroke..strokeWidth = 1.65,
        );
        canvas.drawLine(
          const Offset(18.6, 7.8),
          const Offset(12.0, 11.4),
          stroke..strokeWidth = 1.65,
        );
        canvas.drawLine(
          const Offset(12.0, 11.4),
          const Offset(12.0, 19.4),
          stroke..strokeWidth = 1.65,
        );

      case ScanNutritionIconKind.ingredients:
        // Kartu daftar komposisi bahan pada kemasan.
        final card = RRect.fromRectAndRadius(
          const Rect.fromLTWH(4.8, 4.4, 14.4, 15.2),
          const Radius.circular(3.0),
        );
        canvas.drawRRect(card, fill);
        canvas.drawRRect(card, stroke);
        canvas.drawLine(const Offset(8.2, 8.8), const Offset(15.8, 8.8), stroke..strokeWidth = 1.7);
        canvas.drawLine(
          const Offset(8.2, 12.2),
          const Offset(15.8, 12.2),
          stroke..strokeWidth = 1.7,
        );
        canvas.drawLine(
          const Offset(8.2, 15.6),
          const Offset(13.2, 15.6),
          stroke..strokeWidth = 1.7,
        );

      case ScanNutritionIconKind.drink:
        // Gelas minuman bertutup dengan sedotan minimalis.
        final cup = Path()
          ..moveTo(7.4, 8.6)
          ..lineTo(16.6, 8.6)
          ..lineTo(15.3, 18.8)
          ..quadraticBezierTo(15.1, 20.0, 13.8, 20.0)
          ..lineTo(10.2, 20.0)
          ..quadraticBezierTo(8.9, 20.0, 8.7, 18.8)
          ..close();
        canvas.drawPath(cup, fill);
        canvas.drawPath(cup, stroke);
        canvas.drawLine(const Offset(6.2, 8.6), const Offset(17.8, 8.6), stroke);
        final straw = Path()
          ..moveTo(12.2, 8.6)
          ..lineTo(13.2, 4.4)
          ..lineTo(15.8, 4.4);
        canvas.drawPath(straw, stroke);

      case ScanNutritionIconKind.snack:
        // Biskuit/kue kering kotak membulat dengan titik panggang.
        final biscuit = RRect.fromRectAndRadius(
          const Rect.fromLTWH(4.8, 4.8, 14.4, 14.4),
          const Radius.circular(4.2),
        );
        canvas.drawRRect(biscuit, fill);
        canvas.drawRRect(biscuit, stroke);
        canvas.drawCircle(const Offset(9.4, 9.4), 1.0, dot);
        canvas.drawCircle(const Offset(14.6, 9.4), 1.0, dot);
        canvas.drawCircle(const Offset(12.0, 12.0), 1.0, dot);
        canvas.drawCircle(const Offset(9.4, 14.6), 1.0, dot);
        canvas.drawCircle(const Offset(14.6, 14.6), 1.0, dot);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScanNutritionIconPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.fillColor != fillColor;
  }
}
