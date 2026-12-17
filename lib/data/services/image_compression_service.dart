import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf_creator/domain/models/pdf_page_config.dart';

class ImageCompressionService {
  const ImageCompressionService();

  Uint8List processImage(
    Uint8List rawBytes,
    ImageCompressionPreset preset, {
    int quarterTurns = 0,
  }) {
    if (preset == ImageCompressionPreset.original && quarterTurns % 4 == 0) {
      return rawBytes;
    }

    try {
      // Decode only common camera/gallery formats (JPEG, PNG, WebP) so Dart AOT
      // tree-shakes heavy TIFF, PSD, OpenEXR, HDR, TGA, PVR, and GIF codecs.
      final decoded =
          img.decodeJpg(rawBytes) ??
          img.decodePng(rawBytes) ??
          img.decodeWebP(rawBytes);
      if (decoded == null) return rawBytes;

      var processed = img.bakeOrientation(decoded);

      final normalizedTurns = quarterTurns % 4;
      if (normalizedTurns != 0) {
        processed = img.copyRotate(processed, angle: normalizedTurns * 90);
      }

      final maxDim = preset.maxDimension;
      if (maxDim > 0 &&
          (processed.width > maxDim || processed.height > maxDim)) {
        if (processed.width >= processed.height) {
          processed = img.copyResize(
            processed,
            width: maxDim,
            interpolation: img.Interpolation.linear,
          );
        } else {
          processed = img.copyResize(
            processed,
            height: maxDim,
            interpolation: img.Interpolation.linear,
          );
        }
      }

      if (preset == ImageCompressionPreset.original) {
        return Uint8List.fromList(img.encodePng(processed));
      }

      return Uint8List.fromList(
        img.encodeJpg(processed, quality: preset.jpegQuality),
      );
    } catch (_) {
      return rawBytes;
    }
  }
}
