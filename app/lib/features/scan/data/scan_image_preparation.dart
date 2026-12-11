import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;

/// Normalisasi foto setelah ML Kit, sebelum unggah. Enkode ulang membuang EXIF.
Future<Uint8List> prepareScanImage(Uint8List bytes) => compute(_encodeScanJpeg, bytes);

Uint8List _encodeScanJpeg(Uint8List bytes) {
  final decoder = image.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (decoder == null ||
      info == null ||
      info.numFrames != 1 ||
      info.width * info.height > 24000000) {
    throw const FormatException('Foto terlalu besar atau formatnya tidak didukung.');
  }
  final decoded = decoder.decodeFrame(0);
  if (decoded == null) throw const FormatException('Foto tidak bisa dibuka.');
  final oriented = image.bakeOrientation(decoded)..exif = image.ExifData();
  const maxSide = 1280;
  final longest = oriented.width > oriented.height ? oriented.width : oriented.height;
  final resized = longest <= maxSide
      ? oriented
      : image.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? maxSide : null,
          height: oriented.height > oriented.width ? maxSide : null,
          interpolation: image.Interpolation.average,
        );
  return image.encodeJpg(resized, quality: 82);
}
