import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Kumpulan ikon vektor Flex Duo bergaya duotone sesuai desain SVG seporsee.
abstract final class SeporseeIcons {
  /// Ikon pensil untuk aksi edit profil.
  static Widget edit({double size = 24}) {
    return _SvgVectorIcon(
      size: size,
      painter: const _EditIconPainter(),
    );
  }

  /// Ikon dokumen untuk menu Syarat & Ketentuan dan Privasi.
  static Widget document({double size = 25}) {
    return _SvgVectorIcon(
      size: size,
      painter: const _DocumentIconPainter(),
    );
  }

  /// Ikon perisai centang untuk menu pengelolaan foto dan data tersimpan.
  static Widget shieldCheck({double size = 25}) {
    return _SvgVectorIcon(
      size: size,
      painter: const _ShieldCheckIconPainter(),
    );
  }

  /// Ikon gembok untuk menu keluar dari akun.
  static Widget lock({double size = 25}) {
    return _SvgVectorIcon(
      size: size,
      painter: const _LockIconPainter(),
    );
  }

  /// Ikon panah kanan tipis pada baris daftar menu.
  static Widget chevronRight({
    double size = 24,
    Color color = AppColors.textMuted,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _ChevronRightPainter(color: color),
    );
  }

  /// Ikon tab Beranda untuk bilah navigasi bawah.
  static Widget navHome({
    required bool active,
    double size = 26,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _NavHomePainter(active: active),
    );
  }

  /// Ikon tab Asisten AI untuk bilah navigasi bawah.
  static Widget navAssistant({
    required bool active,
    double size = 26,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _NavAssistantPainter(active: active),
    );
  }

  /// Ikon reticle pemindaian di tombol tengah bilah navigasi bawah.
  static Widget navScan({double size = 28}) {
    return _SvgVectorIcon(
      size: size,
      painter: const _NavScanPainter(),
    );
  }

  /// Ikon tab Riwayat untuk bilah navigasi bawah.
  static Widget navHistory({
    required bool active,
    double size = 26,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _NavHistoryPainter(active: active),
    );
  }

  /// Ikon tab Profil untuk bilah navigasi bawah.
  static Widget navProfile({
    required bool active,
    double size = 26,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _NavProfilePainter(active: active),
    );
  }

  /// Ikon kamera Flex Duo untuk CTA Scan Makanan, Asisten, dan tombol Jepret.
  static Widget camera({
    double size = 22,
    Color strokeColor = AppColors.textInk,
    Color? fillColor = AppColors.iconTintFill,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _CameraIconPainter(
        strokeColor: strokeColor,
        fillColor: fillColor,
      ),
    );
  }

  /// Ikon galeri foto Flex Duo untuk Beranda dan layar Scan Kamera.
  static Widget gallery({
    double size = 22,
    Color strokeColor = AppColors.actionGreen,
    bool duotoneFill = true,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _GalleryIconPainter(
        strokeColor: strokeColor,
        duotoneFill: duotoneFill,
      ),
    );
  }

  /// Ikon chat-bubble bergaris Flex Duo untuk Asisten Gizi AI.
  static Widget assistant({
    double size = 22,
    Color strokeColor = AppColors.actionGreen,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _AssistantIconPainter(strokeColor: strokeColor),
    );
  }

  /// Ikon pembanding dua kolom Flex Duo untuk tombol mode Asisten AI.
  static Widget compare({
    double size = 20,
    Color strokeColor = AppColors.actionGreen,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _CompareIconPainter(strokeColor: strokeColor),
    );
  }

  /// Ikon pesawat kertas Flex Duo untuk tombol kirim pesan Asisten AI.
  static Widget send({
    double size = 20,
    Color strokeColor = AppColors.surface,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _SendIconPainter(strokeColor: strokeColor),
    );
  }

  /// Ikon mikrofon Flex Duo untuk dikte catatan porsi makanan.
  static Widget mic({
    double size = 22,
    Color strokeColor = AppColors.textInk,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _MicIconPainter(strokeColor: strokeColor),
    );
  }

  /// Ikon petir Flex Duo untuk tombol lampu kilat layar Scan Kamera.
  static Widget flash({
    double size = 22,
    Color strokeColor = AppColors.actionGreen,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _FlashIconPainter(strokeColor: strokeColor),
    );
  }

  /// Ikon reticle scan berwarna hijau/kustom untuk kartu sajian terbaru Beranda.
  static Widget scanReticle({
    double size = 24,
    Color strokeColor = AppColors.actionGreen,
  }) {
    return _SvgVectorIcon(
      size: size,
      painter: _ColoredScanReticlePainter(strokeColor: strokeColor),
    );
  }
}

final class _SvgVectorIcon extends StatelessWidget {
  const _SvgVectorIcon({
    required this.size,
    required this.painter,
  });

  final double size;
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: painter),
    );
  }
}

Paint _duotoneFillPaint({double opacity = 0.85}) {
  return Paint()
    ..color = AppColors.iconTintFill.withValues(alpha: opacity)
    ..style = PaintingStyle.fill;
}

Paint _strokePaint({
  required Color color,
  double width = 1.95,
  StrokeCap cap = StrokeCap.round,
  StrokeJoin join = StrokeJoin.round,
}) {
  return Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = cap
    ..strokeJoin = join;
}

final class _EditIconPainter extends CustomPainter {
  const _EditIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final path = Path()
      ..moveTo(15.5, 4.5)
      ..lineTo(19.5, 8.5)
      ..lineTo(9, 19)
      ..lineTo(5, 19)
      ..lineTo(5, 15)
      ..close();
    canvas.drawPath(path, _duotoneFillPaint());
    canvas.drawPath(
      path,
      _strokePaint(color: AppColors.actionGreen, join: StrokeJoin.round),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

final class _DocumentIconPainter extends CustomPainter {
  const _DocumentIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final doc = Path()
      ..moveTo(6, 4)
      ..lineTo(14, 4)
      ..lineTo(18, 8)
      ..lineTo(18, 19)
      ..arcToPoint(
        const Offset(17, 20),
        radius: const Radius.circular(1),
      )
      ..lineTo(7, 20)
      ..arcToPoint(
        const Offset(6, 19),
        radius: const Radius.circular(1),
      )
      ..close();
    canvas.drawPath(doc, _duotoneFillPaint());
    canvas.drawPath(doc, _strokePaint(color: AppColors.actionGreen));
    final stroke = _strokePaint(color: AppColors.actionGreen);
    canvas.drawLine(const Offset(9, 11.5), const Offset(15, 11.5), stroke);
    canvas.drawLine(const Offset(9, 15.2), const Offset(13.5, 15.2), stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

final class _ShieldCheckIconPainter extends CustomPainter {
  const _ShieldCheckIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final shield = Path()
      ..moveTo(12, 3.5)
      ..lineTo(5.5, 6.2)
      ..lineTo(5.5, 11.5)
      ..cubicTo(5.5, 15.8, 8.3, 19.4, 12, 20.6)
      ..cubicTo(15.7, 19.4, 18.5, 15.8, 18.5, 11.5)
      ..lineTo(18.5, 6.2)
      ..close();
    canvas.drawPath(shield, _duotoneFillPaint());
    canvas.drawPath(shield, _strokePaint(color: AppColors.actionGreen));

    final check = Path()
      ..moveTo(9.4, 11.8)
      ..lineTo(11.2, 13.6)
      ..lineTo(14.8, 9.8);
    canvas.drawPath(check, _strokePaint(color: AppColors.actionGreen));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

final class _LockIconPainter extends CustomPainter {
  const _LockIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(5.5, 10, 13, 10),
      const Radius.circular(3),
    );
    canvas.drawRRect(body, _duotoneFillPaint());
    canvas.drawRRect(body, _strokePaint(color: AppColors.actionGreen));

    final shackle = Path()
      ..moveTo(8.5, 10)
      ..lineTo(8.5, 7.5)
      ..arcToPoint(
        const Offset(15.5, 7.5),
        radius: const Radius.circular(3.5),
      )
      ..lineTo(15.5, 10);
    canvas.drawPath(shackle, _strokePaint(color: AppColors.actionGreen));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

final class _ChevronRightPainter extends CustomPainter {
  const _ChevronRightPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final path = Path()
      ..moveTo(9, 6)
      ..lineTo(15, 12)
      ..lineTo(9, 18);
    canvas.drawPath(path, _strokePaint(color: color));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChevronRightPainter oldDelegate) => oldDelegate.color != color;
}

final class _NavHomePainter extends CustomPainter {
  const _NavHomePainter({required this.active});

  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final path = Path()
      ..moveTo(5, 10.5)
      ..lineTo(12, 4.5)
      ..lineTo(19, 10.5)
      ..lineTo(19, 18.8)
      ..arcToPoint(const Offset(17.8, 20), radius: const Radius.circular(1.2))
      ..lineTo(14.5, 20)
      ..lineTo(14.5, 14.5)
      ..lineTo(9.5, 14.5)
      ..lineTo(9.5, 20)
      ..lineTo(6.2, 20)
      ..arcToPoint(const Offset(5, 18.8), radius: const Radius.circular(1.2))
      ..close();
    if (active) {
      canvas.drawPath(path, _duotoneFillPaint(opacity: 0.9));
    }
    canvas.drawPath(
      path,
      _strokePaint(
        color: active ? AppColors.textInk : AppColors.textMuted,
        width: 2.0,
      ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NavHomePainter oldDelegate) => oldDelegate.active != active;
}

final class _NavAssistantPainter extends CustomPainter {
  const _NavAssistantPainter({required this.active});

  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final bubble = Path()
      ..moveTo(4.5, 7)
      ..arcToPoint(const Offset(7.5, 4), radius: const Radius.circular(3))
      ..lineTo(16.5, 4)
      ..arcToPoint(const Offset(19.5, 7), radius: const Radius.circular(3))
      ..lineTo(19.5, 14)
      ..arcToPoint(const Offset(16.5, 17), radius: const Radius.circular(3))
      ..lineTo(9.6, 17)
      ..lineTo(5.8, 19.9)
      ..cubicTo(5.14, 20.4, 4.5, 19.93, 4.5, 19.1)
      ..close();
    if (active) {
      canvas.drawPath(bubble, _duotoneFillPaint(opacity: 0.9));
    }
    final stroke = _strokePaint(
      color: active ? AppColors.textInk : AppColors.textMuted,
      width: 2.0,
    );
    canvas.drawPath(bubble, stroke);
    canvas.drawLine(const Offset(8.5, 9), const Offset(15.5, 9), stroke);
    canvas.drawLine(const Offset(8.5, 12.5), const Offset(13.2, 12.5), stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NavAssistantPainter oldDelegate) => oldDelegate.active != active;
}

final class _NavScanPainter extends CustomPainter {
  const _NavScanPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = _strokePaint(color: AppColors.surface, width: 2.05);
    // 4 sudut viewfinder membulat modern
    final corners = Path()
      ..moveTo(3.8, 8.2)
      ..lineTo(3.8, 6.2)
      ..arcToPoint(const Offset(6.2, 3.8), radius: const Radius.circular(2.4))
      ..lineTo(8.2, 3.8)
      ..moveTo(15.8, 3.8)
      ..lineTo(17.8, 3.8)
      ..arcToPoint(const Offset(20.2, 6.2), radius: const Radius.circular(2.4))
      ..lineTo(20.2, 8.2)
      ..moveTo(20.2, 15.8)
      ..lineTo(20.2, 17.8)
      ..arcToPoint(const Offset(17.8, 20.2), radius: const Radius.circular(2.4))
      ..lineTo(15.8, 20.2)
      ..moveTo(8.2, 20.2)
      ..lineTo(6.2, 20.2)
      ..arcToPoint(const Offset(3.8, 17.8), radius: const Radius.circular(2.4))
      ..lineTo(3.8, 15.8);
    canvas.drawPath(corners, stroke);

    // Kilau AI 4-titik di tengah sebagai ikon smart food scan
    final sparkle = Path()
      ..moveTo(12, 6.6)
      ..quadraticBezierTo(12.35, 11.4, 17.2, 12)
      ..quadraticBezierTo(12.35, 12.6, 12, 17.4)
      ..quadraticBezierTo(11.65, 12.6, 6.8, 12)
      ..quadraticBezierTo(11.65, 11.4, 12, 6.6)
      ..close();
    canvas.drawPath(
      sparkle,
      Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.fill,
    );

    // Aksen titik kilau kecil di sudut kanan atas
    canvas.drawCircle(
      const Offset(16.6, 7.4),
      1.15,
      Paint()
        ..color = AppColors.surface.withValues(alpha: 0.9)
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

final class _NavHistoryPainter extends CustomPainter {
  const _NavHistoryPainter({required this.active});

  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    if (active) {
      canvas.drawCircle(const Offset(12, 12), 8.2, _duotoneFillPaint(opacity: 0.9));
    }
    final stroke = _strokePaint(
      color: active ? AppColors.textInk : AppColors.textMuted,
      width: 2.0,
    );
    canvas.drawCircle(const Offset(12, 12), 8.2, stroke);
    final hands = Path()
      ..moveTo(12, 7.8)
      ..lineTo(12, 12.2)
      ..lineTo(14.8, 14);
    canvas.drawPath(hands, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NavHistoryPainter oldDelegate) => oldDelegate.active != active;
}

final class _NavProfilePainter extends CustomPainter {
  const _NavProfilePainter({required this.active});

  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    if (active) {
      canvas.drawCircle(const Offset(12, 8), 3.6, _duotoneFillPaint(opacity: 0.9));
    }
    final stroke = _strokePaint(
      color: active ? AppColors.textInk : AppColors.textMuted,
      width: 2.0,
    );
    canvas.drawCircle(const Offset(12, 8), 3.6, stroke);
    final shoulders = Path()
      ..moveTo(5, 19.5)
      ..cubicTo(5, 16.2, 8.13, 14, 12, 14)
      ..cubicTo(15.87, 14, 19, 16.2, 19, 19.5);
    canvas.drawPath(shoulders, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NavProfilePainter oldDelegate) => oldDelegate.active != active;
}

final class _CameraIconPainter extends CustomPainter {
  const _CameraIconPainter({
    required this.strokeColor,
    required this.fillColor,
  });

  final Color strokeColor;
  final Color? fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final body = Path()
      ..moveTo(4, 8)
      ..arcToPoint(const Offset(6, 6), radius: const Radius.circular(2))
      ..lineTo(8.2, 6)
      ..lineTo(9.6, 4.2)
      ..lineTo(14.4, 4.2)
      ..lineTo(15.8, 6)
      ..lineTo(18, 6)
      ..arcToPoint(const Offset(20, 8), radius: const Radius.circular(2))
      ..lineTo(20, 17.5)
      ..arcToPoint(const Offset(18, 19.5), radius: const Radius.circular(2))
      ..lineTo(6, 19.5)
      ..arcToPoint(const Offset(4, 17.5), radius: const Radius.circular(2))
      ..close();
    if (fillColor != null) {
      canvas.drawPath(
        body,
        Paint()
          ..color = fillColor!.withValues(alpha: 0.85)
          ..style = PaintingStyle.fill,
      );
    }
    final stroke = _strokePaint(color: strokeColor);
    canvas.drawPath(body, stroke);
    if (fillColor != null) {
      canvas.drawCircle(
        const Offset(12, 12.5),
        3.4,
        Paint()
          ..color = AppColors.surface
          ..style = PaintingStyle.fill,
      );
    }
    canvas.drawCircle(const Offset(12, 12.5), 3.4, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CameraIconPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor || oldDelegate.fillColor != fillColor;
}

final class _GalleryIconPainter extends CustomPainter {
  const _GalleryIconPainter({
    required this.strokeColor,
    required this.duotoneFill,
  });

  final Color strokeColor;
  final bool duotoneFill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final frame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4, 4.5, 16, 15),
      const Radius.circular(3),
    );
    if (duotoneFill) {
      canvas.drawRRect(frame, _duotoneFillPaint());
    }
    final stroke = _strokePaint(color: strokeColor);
    canvas.drawRRect(frame, stroke);
    canvas.drawCircle(
      const Offset(9, 9.2),
      1.4,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.fill,
    );
    final hills = Path()
      ..moveTo(5.5, 16.5)
      ..lineTo(10.2, 12)
      ..lineTo(13.4, 14.8)
      ..lineTo(16, 12.6)
      ..lineTo(18.5, 16.5);
    canvas.drawPath(hills, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GalleryIconPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor || oldDelegate.duotoneFill != duotoneFill;
}

final class _AssistantIconPainter extends CustomPainter {
  const _AssistantIconPainter({required this.strokeColor});

  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final bubble = Path()
      ..moveTo(4.5, 7)
      ..arcToPoint(const Offset(7.5, 4), radius: const Radius.circular(3))
      ..lineTo(16.5, 4)
      ..arcToPoint(const Offset(19.5, 7), radius: const Radius.circular(3))
      ..lineTo(19.5, 14)
      ..arcToPoint(const Offset(16.5, 17), radius: const Radius.circular(3))
      ..lineTo(9.6, 17)
      ..lineTo(5.8, 19.9)
      ..cubicTo(5.14, 20.4, 4.5, 19.93, 4.5, 19.1)
      ..close();
    canvas.drawPath(bubble, _duotoneFillPaint());
    final stroke = _strokePaint(color: strokeColor);
    canvas.drawPath(bubble, stroke);
    canvas.drawLine(const Offset(8.5, 9), const Offset(15.5, 9), stroke);
    canvas.drawLine(const Offset(8.5, 12.5), const Offset(13.2, 12.5), stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AssistantIconPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

final class _CompareIconPainter extends CustomPainter {
  const _CompareIconPainter({required this.strokeColor});

  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final left = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4.5, 5, 6, 14),
      const Radius.circular(2.2),
    );
    final right = RRect.fromRectAndRadius(
      const Rect.fromLTWH(13.5, 5, 6, 14),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(left, _duotoneFillPaint());
    canvas.drawRRect(right, _duotoneFillPaint());
    final stroke = _strokePaint(color: strokeColor);
    canvas.drawRRect(left, stroke);
    canvas.drawRRect(right, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompareIconPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

final class _SendIconPainter extends CustomPainter {
  const _SendIconPainter({required this.strokeColor});

  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = _strokePaint(color: strokeColor, width: 1.9);
    final plane = Path()
      ..moveTo(20, 4)
      ..lineTo(3.5, 10.6)
      ..lineTo(10.5, 13.5)
      ..lineTo(13.4, 20.5)
      ..close();
    canvas.drawPath(plane, stroke);
    canvas.drawLine(const Offset(10.5, 13.5), const Offset(20, 4), stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SendIconPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

final class _MicIconPainter extends CustomPainter {
  const _MicIconPainter({required this.strokeColor});

  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final capsule = RRect.fromRectAndRadius(
      const Rect.fromLTWH(9, 4, 6, 10),
      const Radius.circular(3),
    );
    canvas.drawRRect(capsule, _duotoneFillPaint());
    final stroke = _strokePaint(color: strokeColor);
    canvas.drawRRect(capsule, stroke);
    final arc = Path()
      ..moveTo(6.5, 11.5)
      ..arcToPoint(
        const Offset(17.5, 11.5),
        radius: const Radius.circular(5.5),
        clockwise: false,
      );
    canvas.drawPath(arc, stroke);
    canvas.drawLine(const Offset(12, 17), const Offset(12, 20), stroke);
    canvas.drawLine(const Offset(9, 20), const Offset(15, 20), stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MicIconPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

final class _FlashIconPainter extends CustomPainter {
  const _FlashIconPainter({required this.strokeColor});

  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final bolt = Path()
      ..moveTo(13.2, 3.5)
      ..lineTo(6, 13.2)
      ..lineTo(11.6, 13.2)
      ..lineTo(10.8, 20.5)
      ..lineTo(18, 10.8)
      ..lineTo(12.4, 10.8)
      ..close();
    canvas.drawPath(bolt, _duotoneFillPaint());
    canvas.drawPath(bolt, _strokePaint(color: strokeColor));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FlashIconPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

final class _ColoredScanReticlePainter extends CustomPainter {
  const _ColoredScanReticlePainter({required this.strokeColor});

  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = _strokePaint(color: strokeColor, width: 1.95);
    final corners = Path()
      ..moveTo(4.5, 8.5)
      ..lineTo(4.5, 6.5)
      ..arcToPoint(const Offset(6.5, 4.5), radius: const Radius.circular(2))
      ..lineTo(8.5, 4.5)
      ..moveTo(15.5, 4.5)
      ..lineTo(17.5, 4.5)
      ..arcToPoint(const Offset(19.5, 6.5), radius: const Radius.circular(2))
      ..lineTo(19.5, 8.5)
      ..moveTo(19.5, 15.5)
      ..lineTo(19.5, 17.5)
      ..arcToPoint(const Offset(17.5, 19.5), radius: const Radius.circular(2))
      ..lineTo(15.5, 19.5)
      ..moveTo(8.5, 19.5)
      ..lineTo(6.5, 19.5)
      ..arcToPoint(const Offset(4.5, 17.5), radius: const Radius.circular(2))
      ..lineTo(4.5, 15.5);
    canvas.drawPath(corners, stroke);
    canvas.drawCircle(const Offset(12, 12), 3, _duotoneFillPaint());
    canvas.drawCircle(
      const Offset(12, 12),
      3,
      _strokePaint(color: strokeColor, width: 1.85),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ColoredScanReticlePainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}
