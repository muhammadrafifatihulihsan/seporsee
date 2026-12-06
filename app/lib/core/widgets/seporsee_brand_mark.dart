import 'package:flutter/widgets.dart';

/// Lokasi berkas aset merek resmi seporsee di dalam paket `app`.
abstract final class SeporseeBrandAssets {
  /// Jalur aset ikon aplikasi Fresh Mint (`1024x1024`).
  static const String appIconFreshMint = 'assets/brand/seporsee-app-icon-freshmint.png';

  /// Jalur aset wordmark Ink Green (`2400x465`, rasio 800:155) untuk latar terang.
  static const String wordmarkForest = 'assets/brand/seporsee-wordmark-forest.png';
}

/// Menampilkan ikon aplikasi resmi seporsee dengan varian gradien Fresh Mint.
final class SeporseeAppIcon extends StatelessWidget {
  /// Membuat widget [SeporseeAppIcon] dengan ukuran sisi [size].
  const SeporseeAppIcon({
    super.key,
    this.size = 96,
  });

  /// Panjang sisi persegi ikon dalam logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      SeporseeBrandAssets.appIconFreshMint,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

/// Menampilkan wordmark resmi `seporsee` berwarna Ink Green untuk latar terang.
final class SeporseeWordmark extends StatelessWidget {
  /// Membuat widget [SeporseeWordmark] dengan lebar target [width].
  const SeporseeWordmark({
    super.key,
    this.width = 164,
  });

  /// Rasio aspek intrinsik berkas sumber wordmark resmi (`800 / 155`).
  static const double aspectRatio = 800 / 155;

  /// Lebar wordmark dalam logical pixels; tinggi dihitung proporsional.
  final double width;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      SeporseeBrandAssets.wordmarkForest,
      width: width,
      height: width / aspectRatio,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
