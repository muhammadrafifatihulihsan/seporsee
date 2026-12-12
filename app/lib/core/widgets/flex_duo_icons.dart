import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Jenis ikon vektor Flex Duo bawaan sistem desain seporsee.
enum FlexDuoIconKind {
  /// Ikon profil pengguna untuk kolom nama panggilan.
  profile,

  /// Ikon amplop untuk kolom alamat email.
  email,

  /// Ikon gembok untuk kolom kata sandi.
  lock,

  /// Ikon mata terbuka untuk menampilkan kata sandi.
  eye,

  /// Ikon mata tercoret untuk menyembunyikan kata sandi.
  eyeOff,

  /// Ikon panah kiri minimalis untuk tombol kembali.
  chevronLeft,

  /// Ikon informasi melingkar untuk banner petunjuk verifikasi OTP.
  info,

  /// Ikon dokumen untuk bagian Syarat & Ketentuan.
  document,

  /// Ikon perisai centang untuk bagian Kebijakan Privasi.
  shieldCheck,
}

/// Menampilkan ikon vektor Flex Duo dengan isian duotone mint dan garis presisi.
final class FlexDuoIcon extends StatelessWidget {
  /// Membuat widget [FlexDuoIcon] untuk [kind].
  const FlexDuoIcon({
    super.key,
    required this.kind,
    this.size = 24,
    this.strokeColor = AppColors.textMuted,
  });

  /// Bentuk ikon Flex Duo yang digambar.
  final FlexDuoIconKind kind;

  /// Ukuran kotak kanvas ikon dalam logical pixels.
  final double size;

  /// Warna garis luar ikon.
  final Color strokeColor;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _FlexDuoPainter(
            kind: kind,
            strokeColor: strokeColor,
          ),
        ),
      ),
    );
  }
}

final class _FlexDuoPainter extends CustomPainter {
  const _FlexDuoPainter({
    required this.kind,
    required this.strokeColor,
  });

  final FlexDuoIconKind kind;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 24;
    final dx = (size.width - 24 * scale) / 2;
    final dy = (size.height - 24 * scale) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final duoFill = Paint()
      ..color = AppColors.flexDuoFill.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    final stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.95
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case FlexDuoIconKind.profile:
        const center = Offset(12, 8);
        canvas.drawCircle(center, 3.6, duoFill);
        canvas.drawCircle(center, 3.6, stroke);

        final shoulders = Path()
          ..moveTo(5, 19.5)
          ..cubicTo(5, 16.2, 8.13, 14, 12, 14)
          ..cubicTo(15.87, 14, 19, 16.2, 19, 19.5);
        canvas.drawPath(shoulders, stroke);

      case FlexDuoIconKind.email:
        final envelope = RRect.fromRectAndRadius(
          const Rect.fromLTWH(4, 5.5, 16, 13),
          const Radius.circular(3),
        );
        canvas.drawRRect(envelope, duoFill);
        canvas.drawRRect(envelope, stroke);

        final flap = Path()
          ..moveTo(5, 7)
          ..lineTo(12, 12.5)
          ..lineTo(19, 7);
        canvas.drawPath(flap, stroke);

      case FlexDuoIconKind.lock:
        final body = RRect.fromRectAndRadius(
          const Rect.fromLTWH(5.5, 10, 13, 10),
          const Radius.circular(3),
        );
        canvas.drawRRect(body, duoFill);
        canvas.drawRRect(body, stroke);

        final shackle = Path()
          ..moveTo(8.5, 10)
          ..lineTo(8.5, 7.5)
          ..cubicTo(8.5, 5.57, 10.07, 4, 12, 4)
          ..cubicTo(13.93, 4, 15.5, 5.57, 15.5, 7.5)
          ..lineTo(15.5, 10);
        canvas.drawPath(shackle, stroke);

      case FlexDuoIconKind.eye:
        _drawEyeBase(canvas, stroke);

      case FlexDuoIconKind.eyeOff:
        _drawEyeBase(canvas, stroke);
        canvas.drawLine(const Offset(4.5, 4.5), const Offset(19.5, 19.5), stroke);

      case FlexDuoIconKind.chevronLeft:
        final chevron = Path()
          ..moveTo(15, 5)
          ..lineTo(8, 12)
          ..lineTo(15, 19);
        canvas.drawPath(chevron, stroke);

      case FlexDuoIconKind.info:
        final circleFill = Paint()
          ..color = AppColors.surface
          ..style = PaintingStyle.fill;
        const circleCenter = Offset(12, 12);
        canvas.drawCircle(circleCenter, 9, circleFill);
        canvas.drawCircle(circleCenter, 9, stroke);

        final dotFill = Paint()
          ..color = strokeColor
          ..style = PaintingStyle.fill;
        canvas.drawCircle(const Offset(12, 8.2), 1.15, dotFill);
        canvas.drawLine(const Offset(12, 11.2), const Offset(12, 16), stroke);

      case FlexDuoIconKind.document:
        final doc = Path()
          ..moveTo(6, 4)
          ..lineTo(14, 4)
          ..lineTo(18, 8)
          ..lineTo(18, 19)
          ..quadraticBezierTo(18, 20, 17, 20)
          ..lineTo(7, 20)
          ..quadraticBezierTo(6, 20, 6, 19)
          ..close();
        canvas.drawPath(doc, duoFill);
        canvas.drawPath(doc, stroke);
        canvas.drawLine(const Offset(9, 11.5), const Offset(15, 11.5), stroke);
        canvas.drawLine(const Offset(9, 15.2), const Offset(13.5, 15.2), stroke);

      case FlexDuoIconKind.shieldCheck:
        final shield = Path()
          ..moveTo(12, 3.5)
          ..lineTo(5.5, 6.2)
          ..lineTo(5.5, 11.5)
          ..cubicTo(5.5, 15.8, 8.3, 19.4, 12, 20.6)
          ..cubicTo(15.7, 19.4, 18.5, 15.8, 18.5, 11.5)
          ..lineTo(18.5, 6.2)
          ..close();
        canvas.drawPath(shield, duoFill);
        canvas.drawPath(shield, stroke);

        final check = Path()
          ..moveTo(9.4, 11.8)
          ..lineTo(11.2, 13.6)
          ..lineTo(14.8, 9.8);
        canvas.drawPath(check, stroke);
    }

    canvas.restore();
  }

  void _drawEyeBase(Canvas canvas, Paint stroke) {
    final outline = Path()
      ..moveTo(3.5, 12)
      ..cubicTo(5.3, 8.2, 8.4, 6.5, 12, 6.5)
      ..cubicTo(15.6, 6.5, 18.7, 8.2, 20.5, 12)
      ..cubicTo(18.7, 15.8, 15.6, 17.5, 12, 17.5)
      ..cubicTo(8.4, 17.5, 5.3, 15.8, 3.5, 12)
      ..close();
    canvas.drawPath(outline, stroke);

    final pupilFill = Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.fill;
    final pupilStroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    const pupilCenter = Offset(12, 12);
    canvas.drawCircle(pupilCenter, 2.6, pupilFill);
    canvas.drawCircle(pupilCenter, 2.6, pupilStroke);
  }

  @override
  bool shouldRepaint(covariant _FlexDuoPainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.strokeColor != strokeColor;
  }
}

/// Menampilkan ikon merek Google empat warna untuk tombol masuk/daftar Google.
final class GoogleBrandIcon extends StatelessWidget {
  /// Membuat widget [GoogleBrandIcon] berukuran [size].
  const GoogleBrandIcon({
    super.key,
    this.size = 22,
  });

  /// Panjang sisi kanvas ikon dalam logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: const _GoogleBrandPainter(),
        ),
      ),
    );
  }
}

final class _GoogleBrandPainter extends CustomPainter {
  const _GoogleBrandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 24;
    final dx = (size.width - 24 * scale) / 2;
    final dy = (size.height - 24 * scale) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final blue = Path()
      ..moveTo(21.0, 12.2)
      ..cubicTo(21.0, 11.55, 20.94, 10.92, 20.82, 10.3)
      ..lineTo(12, 10.3)
      ..lineTo(12, 13.95)
      ..lineTo(17.08, 13.95)
      ..cubicTo(16.84, 15.16, 16.14, 16.18, 15.12, 16.88)
      ..lineTo(15.12, 19.25)
      ..lineTo(18.24, 19.25)
      ..cubicTo(20.06, 17.56, 21.0, 15.12, 21.0, 12.2)
      ..close();
    canvas.drawPath(blue, Paint()..color = const Color(0xFF4285F4));

    final green = Path()
      ..moveTo(12, 21.2)
      ..cubicTo(14.55, 21.2, 16.7, 20.36, 18.24, 19.25)
      ..lineTo(15.12, 16.88)
      ..cubicTo(14.26, 17.46, 13.18, 17.8, 12, 17.8)
      ..cubicTo(9.55, 17.8, 7.46, 16.14, 6.72, 13.92)
      ..lineTo(3.52, 13.92)
      ..lineTo(3.52, 16.36)
      ..cubicTo(5.08, 19.46, 8.3, 21.2, 12, 21.2)
      ..close();
    canvas.drawPath(green, Paint()..color = const Color(0xFF34A853));

    final yellow = Path()
      ..moveTo(6.72, 13.92)
      ..cubicTo(6.52, 13.32, 6.4, 12.67, 6.4, 12)
      ..cubicTo(6.4, 11.33, 6.52, 10.68, 6.72, 10.08)
      ..lineTo(6.72, 7.64)
      ..lineTo(3.52, 7.64)
      ..cubicTo(2.86, 8.95, 2.5, 10.43, 2.5, 12)
      ..cubicTo(2.5, 13.57, 2.86, 15.05, 3.52, 16.36)
      ..lineTo(6.72, 13.92)
      ..close();
    canvas.drawPath(yellow, Paint()..color = const Color(0xFFFBBC05));

    final red = Path()
      ..moveTo(12, 6.2)
      ..cubicTo(13.38, 6.2, 14.62, 6.68, 15.6, 7.6)
      ..lineTo(18.32, 4.88)
      ..cubicTo(16.68, 3.35, 14.54, 2.8, 12, 2.8)
      ..cubicTo(8.3, 2.8, 5.08, 4.54, 3.52, 7.64)
      ..lineTo(6.72, 10.08)
      ..cubicTo(7.46, 7.86, 9.55, 6.2, 12, 6.2)
      ..close();
    canvas.drawPath(red, Paint()..color = const Color(0xFFEA4335));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GoogleBrandPainter oldDelegate) => false;
}
