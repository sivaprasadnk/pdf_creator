import 'dart:typed_data';
import 'dart:ui';

import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfInspectionResult {
  const PdfInspectionResult({
    required this.pageCount,
    required this.pageSizes,
    this.requiresPassword = false,
    this.errorMessage,
  });

  final int pageCount;
  final List<Size> pageSizes;
  final bool requiresPassword;
  final String? errorMessage;

  bool get isValid =>
      errorMessage == null && !requiresPassword && pageCount > 0;
}

class PageEditInstruction {
  const PageEditInstruction({
    required this.sourcePageIndex,
    this.quarterTurns = 0,
  });

  final int sourcePageIndex;
  final int quarterTurns;

  PageEditInstruction copyWith({int? sourcePageIndex, int? quarterTurns}) {
    return PageEditInstruction(
      sourcePageIndex: sourcePageIndex ?? this.sourcePageIndex,
      quarterTurns: quarterTurns ?? this.quarterTurns,
    );
  }
}

class PdfToolsService {
  const PdfToolsService();

  PdfInspectionResult inspectPdf(Uint8List bytes, {String? password}) {
    PdfDocument? document;
    try {
      document = PdfDocument(inputBytes: bytes, password: password);
      final count = document.pages.count;
      final sizes = <Size>[
        for (var i = 0; i < count; i++) document.pages[i].size,
      ];
      return PdfInspectionResult(pageCount: count, pageSizes: sizes);
    } catch (e) {
      final msg = e.toString().toLowerCase();
      final isPasswordError =
          msg.contains('password') || msg.contains('encrypt');
      return PdfInspectionResult(
        pageCount: 0,
        pageSizes: const [],
        requiresPassword: isPasswordError,
        errorMessage: e.toString(),
      );
    } finally {
      document?.dispose();
    }
  }

  Future<Uint8List> mergePdfs(List<Uint8List> pdfInputs) async {
    if (pdfInputs.isEmpty) {
      throw ArgumentError('Select at least one PDF to merge.');
    }

    final target = PdfDocument();
    final openedSources = <PdfDocument>[];
    try {
      for (final bytes in pdfInputs) {
        final source = PdfDocument(inputBytes: bytes);
        openedSources.add(source);
        for (var i = 0; i < source.pages.count; i++) {
          _appendClonedPage(target, source.pages[i]);
        }
      }
      final saved = await target.save();
      return Uint8List.fromList(saved);
    } finally {
      for (final doc in openedSources) {
        doc.dispose();
      }
      target.dispose();
    }
  }

  Future<Uint8List> organizePages(
    Uint8List sourceBytes,
    List<PageEditInstruction> instructions, {
    String? password,
  }) async {
    if (instructions.isEmpty) {
      throw ArgumentError('At least one page must remain in the output PDF.');
    }

    final source = PdfDocument(inputBytes: sourceBytes, password: password);
    final target = PdfDocument();
    try {
      for (final item in instructions) {
        if (item.sourcePageIndex < 0 ||
            item.sourcePageIndex >= source.pages.count) {
          continue;
        }
        final sourcePage = source.pages[item.sourcePageIndex];
        _appendClonedPage(
          target,
          sourcePage,
          extraQuarterTurns: item.quarterTurns,
        );
      }
      final saved = await target.save();
      return Uint8List.fromList(saved);
    } finally {
      source.dispose();
      target.dispose();
    }
  }

  Future<Uint8List> applyWatermark(
    Uint8List sourceBytes, {
    String? text,
    Uint8List? imageBytes,
    double opacity = 0.18,
    bool diagonal = true,
    double fontSize = 44.0,
    int colorValue = 0xFFDC2626,
    String? password,
  }) async {
    final document = PdfDocument(inputBytes: sourceBytes, password: password);
    try {
      final clampedOpacity = opacity.clamp(0.05, 0.9);
      final r = (colorValue >> 16) & 0xFF;
      final g = (colorValue >> 8) & 0xFF;
      final b = colorValue & 0xFF;
      final brush = PdfSolidBrush(PdfColor(r, g, b));
      final font = PdfStandardFont(
        PdfFontFamily.helvetica,
        fontSize,
        style: PdfFontStyle.bold,
      );
      final bitmap =
          (imageBytes != null && imageBytes.isNotEmpty)
              ? PdfBitmap(imageBytes)
              : null;

      for (var i = 0; i < document.pages.count; i++) {
        final page = document.pages[i];
        final size = page.getClientSize();
        final graphics = page.graphics;
        final state = graphics.save();
        graphics.setTransparency(clampedOpacity);

        if (bitmap != null) {
          final targetW = size.width * 0.42;
          final aspect = bitmap.width > 0 ? bitmap.height / bitmap.width : 1.0;
          final targetH = targetW * aspect;
          graphics.drawImage(
            bitmap,
            Rect.fromLTWH(
              (size.width - targetW) / 2,
              (size.height - targetH) / 2,
              targetW,
              targetH,
            ),
          );
        }

        final cleanText = text?.trim() ?? '';
        if (cleanText.isNotEmpty) {
          final measured = font.measureString(cleanText);
          if (diagonal) {
            graphics.translateTransform(size.width / 2, size.height / 2);
            graphics.rotateTransform(-42);
            graphics.drawString(
              cleanText,
              font,
              brush: brush,
              bounds: Rect.fromLTWH(
                -measured.width / 2,
                -measured.height / 2,
                measured.width + 8,
                measured.height + 8,
              ),
            );
          } else {
            graphics.drawString(
              cleanText,
              font,
              brush: brush,
              bounds: Rect.fromLTWH(
                (size.width - measured.width) / 2,
                (size.height - measured.height) / 2,
                measured.width + 8,
                measured.height + 8,
              ),
            );
          }
        }

        graphics.restore(state);
      }

      final saved = await document.save();
      return Uint8List.fromList(saved);
    } finally {
      document.dispose();
    }
  }

  Future<Uint8List> protectPdf(
    Uint8List sourceBytes, {
    required String userPassword,
    String? ownerPassword,
    bool allowPrint = true,
    bool allowCopy = true,
    String? existingPassword,
  }) async {
    final document = PdfDocument(
      inputBytes: sourceBytes,
      password: existingPassword,
    );
    try {
      final security = document.security;
      security.algorithm = PdfEncryptionAlgorithm.aesx256Bit;
      security.userPassword = userPassword;
      security.ownerPassword =
          (ownerPassword != null && ownerPassword.trim().isNotEmpty)
              ? ownerPassword.trim()
              : userPassword;

      security.permissions.clear();
      if (allowPrint) {
        security.permissions.addAll([
          PdfPermissionsFlags.print,
          PdfPermissionsFlags.fullQualityPrint,
        ]);
      }
      if (allowCopy) {
        security.permissions.addAll([
          PdfPermissionsFlags.copyContent,
          PdfPermissionsFlags.accessibilityCopyContent,
        ]);
      }

      final saved = await document.save();
      return Uint8List.fromList(saved);
    } finally {
      document.dispose();
    }
  }

  Future<Uint8List> unlockPdf(
    Uint8List sourceBytes, {
    required String password,
  }) async {
    final document = PdfDocument(inputBytes: sourceBytes, password: password);
    try {
      document.security.userPassword = '';
      document.security.ownerPassword = '';
      final saved = await document.save();
      return Uint8List.fromList(saved);
    } finally {
      document.dispose();
    }
  }

  List<String> extractTextByPage(Uint8List sourceBytes, {String? password}) {
    final document = PdfDocument(inputBytes: sourceBytes, password: password);
    try {
      final extractor = PdfTextExtractor(document);
      final pages = <String>[];
      for (var i = 0; i < document.pages.count; i++) {
        final rawLines = extractor.extractTextLines(
          startPageIndex: i,
          endPageIndex: i,
        );
        final words = <({Rect bounds, String text})>[];
        for (final line in rawLines) {
          if (line.wordCollection.isNotEmpty) {
            for (final w in line.wordCollection) {
              if (w.text.trim().isNotEmpty) {
                words.add((bounds: w.bounds, text: w.text.trim()));
              }
            }
          } else if (line.text.trim().isNotEmpty) {
            words.add((bounds: line.bounds, text: line.text.trim()));
          }
        }

        if (words.isEmpty) {
          pages.add(
            extractor.extractText(startPageIndex: i, endPageIndex: i).trim(),
          );
          continue;
        }

        final rows = <List<({Rect bounds, String text})>>[];
        for (final word in words) {
          final matchIdx = rows.indexWhere(
            (r) =>
                (r.first.bounds.center.dy - word.bounds.center.dy).abs() <= 5,
          );
          if (matchIdx != -1) {
            rows[matchIdx].add(word);
          } else {
            rows.add([word]);
          }
        }

        rows.sort((a, b) => a.first.bounds.top.compareTo(b.first.bounds.top));

        final formattedRows = <String>[];
        for (final row in rows) {
          row.sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
          final buffer = StringBuffer();
          for (var idx = 0; idx < row.length; idx++) {
            if (idx > 0) {
              final gap = row[idx].bounds.left - row[idx - 1].bounds.right;
              if (gap > 0.8) buffer.write(' ');
            }
            buffer.write(row[idx].text);
          }
          final built = buffer.toString().trim();
          if (built.isNotEmpty) {
            formattedRows.add(built);
          }
        }
        pages.add(formattedRows.join('\n'));
      }
      return pages;
    } finally {
      document.dispose();
    }
  }

  void _appendClonedPage(
    PdfDocument target,
    PdfPage sourcePage, {
    int extraQuarterTurns = 0,
  }) {
    final template = sourcePage.createTemplate();
    final sourceSize = sourcePage.size;
    final turns = extraQuarterTurns % 4;

    final section = target.sections!.add();
    section.pageSettings.setMargins(0);

    final swapped = turns == 1 || turns == 3;
    final outSize =
        swapped
            ? Size(sourceSize.height, sourceSize.width)
            : Size(sourceSize.width, sourceSize.height);
    section.pageSettings.size = outSize;
    section.pageSettings.orientation =
        outSize.width > outSize.height
            ? PdfPageOrientation.landscape
            : PdfPageOrientation.portrait;

    final outPage = section.pages.add();
    final g = outPage.graphics;
    final state = g.save();

    switch (turns) {
      case 1:
        g.translateTransform(outSize.width, 0);
        g.rotateTransform(90);
      case 2:
        g.translateTransform(outSize.width, outSize.height);
        g.rotateTransform(180);
      case 3:
        g.translateTransform(0, outSize.height);
        g.rotateTransform(270);
      default:
        break;
    }

    g.drawPdfTemplate(template, Offset.zero, sourceSize);
    g.restore(state);
  }
}
