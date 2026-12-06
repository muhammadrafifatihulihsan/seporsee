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
    final stroke = _strokePaint(color: AppColors.surface, width: 1.95);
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
    canvas.drawCircle(
      const Offset(12, 12),
      3,
      _strokePaint(color: AppColors.surface, width: 1.85),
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
