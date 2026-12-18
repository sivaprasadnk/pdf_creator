import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_creator/domain/models/pdf_page_config.dart';

class PdfFontService {
  pw.Font? _openSans;
  pw.Font? _arvoRegular;
  pw.Font? _arvoBold;
  pw.Font? _notoEmoji;

  Future<pw.ThemeData> resolveTheme(PdfFontChoice choice) async {
    final unicodeFallback = await _loadAssetFont(
      'assets/OpenSans-Regular.ttf',
      cached: _openSans,
      assign: (f) => _openSans = f,
      fallback: pw.Font.helvetica(),
    );
    final emojiFallback = await _loadNullableAssetFont(
      'assets/NotoEmoji-Regular.ttf',
      cached: _notoEmoji,
      assign: (f) => _notoEmoji = f,
    );
    final fallbacks = [
      unicodeFallback,
      if (emojiFallback != null) emojiFallback,
    ];

    switch (choice) {
      case PdfFontChoice.openSans:
        final bold = await _loadAssetFont(
          'assets/Arvo-Bold.ttf',
          cached: _arvoBold,
          assign: (f) => _arvoBold = f,
          fallback: pw.Font.helveticaBold(),
        );
        return pw.ThemeData.withFont(
          base: unicodeFallback,
          bold: bold,
          italic: pw.Font.helveticaOblique(),
          boldItalic: pw.Font.helveticaBoldOblique(),
          fontFallback: fallbacks,
        );
      case PdfFontChoice.arvo:
        final base = await _loadAssetFont(
          'assets/Arvo-Regular.ttf',
          cached: _arvoRegular,
          assign: (f) => _arvoRegular = f,
          fallback: pw.Font.times(),
        );
        final bold = await _loadAssetFont(
          'assets/Arvo-Bold.ttf',
          cached: _arvoBold,
          assign: (f) => _arvoBold = f,
          fallback: pw.Font.timesBold(),
        );
        return pw.ThemeData.withFont(
          base: base,
          bold: bold,
          italic: pw.Font.timesItalic(),
          boldItalic: pw.Font.timesBoldItalic(),
          fontFallback: fallbacks,
        );
      case PdfFontChoice.helvetica:
        return pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
          italic: pw.Font.helveticaOblique(),
          boldItalic: pw.Font.helveticaBoldOblique(),
          fontFallback: fallbacks,
        );
      case PdfFontChoice.times:
        return pw.ThemeData.withFont(
          base: pw.Font.times(),
          bold: pw.Font.timesBold(),
          italic: pw.Font.timesItalic(),
          boldItalic: pw.Font.timesBoldItalic(),
          fontFallback: fallbacks,
        );
      case PdfFontChoice.courier:
        return pw.ThemeData.withFont(
          base: pw.Font.courier(),
          bold: pw.Font.courierBold(),
          italic: pw.Font.courierOblique(),
          boldItalic: pw.Font.courierBoldOblique(),
          fontFallback: fallbacks,
        );
    }
  }

  Future<pw.Font> _loadAssetFont(
    String assetPath, {
    required pw.Font? cached,
    required void Function(pw.Font) assign,
    required pw.Font fallback,
  }) async {
    final loaded = await _loadNullableAssetFont(
      assetPath,
      cached: cached,
      assign: assign,
    );
    return loaded ?? fallback;
  }

  Future<pw.Font?> _loadNullableAssetFont(
    String assetPath, {
    required pw.Font? cached,
    required void Function(pw.Font) assign,
  }) async {
    if (cached != null) return cached;
    try {
      final data = await rootBundle.load(assetPath);
      if (data.lengthInBytes == 0) return null;
      final font = pw.Font.ttf(data);
      assign(font);
      return font;
    } catch (_) {
      return null;
    }
  }
}
