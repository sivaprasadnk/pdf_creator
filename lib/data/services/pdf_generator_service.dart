import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_creator/data/services/image_compression_service.dart';
import 'package:pdf_creator/data/services/pdf_font_service.dart';
import 'package:pdf_creator/data/services/pdf_tools_service.dart';
import 'package:pdf_creator/domain/models/document_block.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';

class ImagePageEntry {
  const ImagePageEntry({
    required this.bytes,
    this.caption = '',
    this.quarterTurns = 0,
  });

  final Uint8List bytes;
  final String caption;
  final int quarterTurns;

  ImagePageEntry copyWith({
    Uint8List? bytes,
    String? caption,
    int? quarterTurns,
  }) {
    return ImagePageEntry(
      bytes: bytes ?? this.bytes,
      caption: caption ?? this.caption,
      quarterTurns: quarterTurns ?? this.quarterTurns,
    );
  }
}

class PdfGeneratorService {
  PdfGeneratorService({
    PdfFontService? fontService,
    ImageCompressionService? compressionService,
    PdfToolsService? toolsService,
  }) : _fontService = fontService ?? PdfFontService(),
       _compressionService =
           compressionService ?? const ImageCompressionService(),
       _toolsService = toolsService ?? const PdfToolsService();

  final PdfFontService _fontService;
  final ImageCompressionService _compressionService;
  final PdfToolsService _toolsService;

  Future<Uint8List> generateStudioDocument({
    required String title,
    required List<DocumentBlock> blocks,
    required PdfPageConfig config,
    bool applyExportPassword = true,
  }) async {
    final fontTheme = await _fontService.resolveTheme(config.fontChoice);
    final doc = pw.Document(title: title, creator: 'PDF Creator Studio');

    final pageTheme = _buildPageTheme(config, fontTheme);

    doc.addPage(
      pw.MultiPage(
        pageTheme: pageTheme,
        header: (context) => _buildHeader(context, config),
        footer: (context) => _buildFooter(context, config),
        build: (context) {
          if (blocks.isEmpty) {
            return [
              pw.Text(
                title.trim().isEmpty ? 'Untitled Document' : title.trim(),
                style: pw.TextStyle(
                  fontSize: config.baseFontSize + 6,
                  fontWeight: pw.FontWeight.bold,
                  color: config.pdfAccentColor,
                ),
              ),
            ];
          }
          return [
            for (final block in blocks) ...[
              _renderBlock(block, config),
              if (block is! PageBreakBlock) pw.SizedBox(height: 10),
            ],
          ];
        },
      ),
    );

    final rawBytes = await doc.save();
    return _finalizeBytes(rawBytes, config, applyExportPassword);
  }

  Future<Uint8List> generateImagesPdf({
    required String title,
    required List<ImagePageEntry> images,
    required PdfPageConfig config,
    int imagesPerPage = 1,
    bool coverFit = false,
    bool applyExportPassword = true,
  }) async {
    final fontTheme = await _fontService.resolveTheme(config.fontChoice);
    final doc = pw.Document(title: title, creator: 'PDF Creator Studio');
    final pageTheme = _buildPageTheme(config, fontTheme);

    final processedImages = [
      for (final entry in images)
        entry.copyWith(
          bytes: _compressionService.processImage(
            entry.bytes,
            config.imageCompression,
            quarterTurns: entry.quarterTurns,
          ),
        ),
    ];

    final perPage = imagesPerPage.clamp(1, 4);
    for (var i = 0; i < processedImages.length; i += perPage) {
      final end =
          (i + perPage < processedImages.length)
              ? i + perPage
              : processedImages.length;
      final chunk = processedImages.sublist(i, end);

      doc.addPage(
        pw.Page(
          pageTheme: pageTheme,
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, config),
                pw.Expanded(
                  child: _buildImageChunkLayout(
                    chunk,
                    perPage: perPage,
                    coverFit: coverFit,
                    config: config,
                  ),
                ),
                _buildFooter(context, config),
              ],
            );
          },
        ),
      );
    }

    final rawBytes = await doc.save();
    return _finalizeBytes(rawBytes, config, applyExportPassword);
  }

  Future<Uint8List> generateQrSheetPdf({
    required String title,
    required String subtitle,
    required String payload,
    required BarcodeSymbology symbology,
    required PdfPageConfig config,
    int copiesPerPage = 1,
    bool showRawData = true,
    bool applyExportPassword = true,
  }) async {
    final fontTheme = await _fontService.resolveTheme(config.fontChoice);
    final doc = pw.Document(title: title, creator: 'PDF Creator Studio');
    final pageTheme = _buildPageTheme(config, fontTheme);
    final barcode = _resolveBarcode(symbology);

    doc.addPage(
      pw.Page(
        pageTheme: pageTheme,
        build: (context) {
          if (copiesPerPage <= 1) {
            return pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildHeader(context, config),
                pw.Container(
                  padding: const pw.EdgeInsets.all(28),
                  decoration: pw.BoxDecoration(
                    borderRadius: pw.BorderRadius.circular(14),
                    border: pw.Border.all(
                      color: config.pdfAccentColor,
                      width: 1.5,
                    ),
                  ),
                  child: pw.Column(
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      if (title.trim().isNotEmpty)
                        pw.Text(
                          title.trim(),
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            color: config.pdfAccentColor,
                          ),
                        ),
                      if (subtitle.trim().isNotEmpty) ...[
                        pw.SizedBox(height: 6),
                        pw.Text(
                          subtitle.trim(),
                          textAlign: pw.TextAlign.center,
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                      pw.SizedBox(height: 22),
                      pw.BarcodeWidget(
                        barcode: barcode,
                        data: payload.isEmpty ? 'https://example.com' : payload,
                        width: symbology == BarcodeSymbology.qrCode ? 200 : 280,
                        height:
                            symbology == BarcodeSymbology.qrCode ? 200 : 100,
                        drawText: symbology != BarcodeSymbology.qrCode,
                      ),
                      if (showRawData &&
                          symbology == BarcodeSymbology.qrCode) ...[
                        pw.SizedBox(height: 14),
                        pw.Text(
                          payload,
                          textAlign: pw.TextAlign.center,
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _buildFooter(context, config),
              ],
            );
          }

          final columns = copiesPerPage <= 4 ? 2 : 3;
          final rows = (copiesPerPage / columns).ceil();

          return pw.Column(
            children: [
              _buildHeader(context, config),
              pw.Expanded(
                child: pw.Column(
                  children: [
                    for (var r = 0; r < rows; r++)
                      pw.Expanded(
                        child: pw.Row(
                          children: [
                            for (var c = 0; c < columns; c++)
                              pw.Expanded(
                                child:
                                    (r * columns + c < copiesPerPage)
                                        ? pw.Container(
                                          margin: const pw.EdgeInsets.all(6),
                                          padding: const pw.EdgeInsets.all(10),
                                          decoration: pw.BoxDecoration(
                                            borderRadius: pw
                                                .BorderRadius.circular(8),
                                            border: pw.Border.all(
                                              color: PdfColors.grey400,
                                              width: 0.8,
                                            ),
                                          ),
                                          child: pw.Column(
                                            mainAxisAlignment:
                                                pw.MainAxisAlignment.center,
                                            children: [
                                              if (title.trim().isNotEmpty)
                                                pw.Text(
                                                  title.trim(),
                                                  maxLines: 1,
                                                  style: pw.TextStyle(
                                                    fontSize: 10,
                                                    fontWeight:
                                                        pw.FontWeight.bold,
                                                    color:
                                                        config.pdfAccentColor,
                                                  ),
                                                ),
                                              pw.SizedBox(height: 6),
                                              pw.Expanded(
                                                child: pw.BarcodeWidget(
                                                  barcode: barcode,
                                                  data:
                                                      payload.isEmpty
                                                          ? 'https://example.com'
                                                          : payload,
                                                  drawText:
                                                      symbology !=
                                                      BarcodeSymbology.qrCode,
                                                ),
                                              ),
                                              if (subtitle
                                                  .trim()
                                                  .isNotEmpty) ...[
                                                pw.SizedBox(height: 4),
                                                pw.Text(
                                                  subtitle.trim(),
                                                  maxLines: 1,
                                                  style: const pw.TextStyle(
                                                    fontSize: 8,
                                                    color: PdfColors.grey700,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        )
                                        : pw.SizedBox(),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              _buildFooter(context, config),
            ],
          );
        },
      ),
    );

    final rawBytes = await doc.save();
    return _finalizeBytes(rawBytes, config, applyExportPassword);
  }

  pw.PageTheme _buildPageTheme(PdfPageConfig config, pw.ThemeData fontTheme) {
    final processedWatermark =
        config.watermarkImageBytes != null
            ? _compressionService.processImage(
              config.watermarkImageBytes!,
              ImageCompressionPreset.compact,
            )
            : null;

    return pw.PageTheme(
      pageFormat: config.resolvedPageFormat,
      margin: pw.EdgeInsets.all(config.marginPoints),
      theme: fontTheme,
      buildBackground: (context) {
        return pw.FullPage(
          ignoreMargins: false,
          child: pw.Stack(
            alignment: pw.Alignment.center,
            children: [
              if (config.showPageBorder)
                pw.Positioned.fill(
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: config.pdfAccentColor,
                        width: 1.0,
                      ),
                    ),
                  ),
                ),
              if (processedWatermark != null)
                pw.Opacity(
                  opacity: config.watermarkOpacity.clamp(0.04, 0.7),
                  child: pw.Image(
                    pw.MemoryImage(processedWatermark),
                    width: 240,
                    fit: pw.BoxFit.contain,
                  ),
                ),
              if (config.watermarkText.trim().isNotEmpty)
                pw.Opacity(
                  opacity: config.watermarkOpacity.clamp(0.04, 0.7),
                  child: pw.Transform.rotateBox(
                    angle: 0.65,
                    child: pw.Text(
                      config.watermarkText.trim(),
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 48,
                        fontWeight: pw.FontWeight.bold,
                        color: config.pdfAccentColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  pw.Widget _buildHeader(pw.Context context, PdfPageConfig config) {
    if (config.headerText.trim().isEmpty) {
      return pw.SizedBox.shrink();
    }
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      padding: const pw.EdgeInsets.only(bottom: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.6),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Text(
              config.headerText.trim(),
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context, PdfPageConfig config) {
    final hasFooter = config.footerText.trim().isNotEmpty;
    if (!hasFooter && !config.showPageNumbers) {
      return pw.SizedBox.shrink();
    }
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.6),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child:
                hasFooter
                    ? pw.Text(
                      config.footerText.trim(),
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey600,
                      ),
                    )
                    : pw.SizedBox.shrink(),
          ),
          if (config.showPageNumbers)
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
        ],
      ),
    );
  }

  pw.Widget _renderBlock(DocumentBlock block, PdfPageConfig config) {
    final contentPadding =
        config.showPageBorder
            ? const pw.EdgeInsets.symmetric(horizontal: 10)
            : pw.EdgeInsets.zero;

    final inner = switch (block) {
      HeadingBlock() => _renderHeading(block, config),
      ParagraphBlock() => _renderParagraph(block, config),
      BulletListBlock() => _renderBulletList(block, config),
      ImageBlock() => _renderImage(block, config),
      TableBlock() => _renderTable(block, config),
      QrBarcodeBlock() => _renderQrBarcode(block, config),
      CalloutBlock() => _renderCallout(block, config),
      KeyValueBlock() => _renderKeyValue(block, config),
      DividerBlock() => pw.Padding(
        padding: pw.EdgeInsets.symmetric(vertical: block.verticalSpacing / 2),
        child: pw.Divider(thickness: block.thickness, color: PdfColors.grey300),
      ),
      PageBreakBlock() => pw.NewPage(),
    };

    if (block is PageBreakBlock || !config.showPageBorder) return inner;
    return pw.Padding(padding: contentPadding, child: inner);
  }

  pw.Widget _renderHeading(HeadingBlock block, PdfPageConfig config) {
    final text = block.text.trim().isEmpty ? 'Untitled Heading' : block.text;
    final color =
        block.useAccentColor ? config.pdfAccentColor : PdfColors.grey900;

    return pw.Container(
      width: double.infinity,
      padding:
          block.showUnderline
              ? const pw.EdgeInsets.only(bottom: 6)
              : pw.EdgeInsets.zero,
      decoration:
          block.showUnderline
              ? pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: color, width: 1.4),
                ),
              )
              : null,
      child: pw.Text(
        text,
        textAlign: _mapAlign(block.align),
        style: pw.TextStyle(
          fontSize: block.level.fontSize,
          fontWeight: pw.FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  pw.Widget _renderParagraph(ParagraphBlock block, PdfPageConfig config) {
    if (block.text.trim().isEmpty) return pw.SizedBox.shrink();
    return pw.SizedBox(
      width: double.infinity,
      child: pw.Text(
        block.text,
        textAlign: _mapAlign(block.align),
        style: pw.TextStyle(
          lineSpacing: 2.5,
          fontSize: (config.baseFontSize + block.fontSizeDelta).clamp(
            7.0,
            36.0,
          ),
          fontWeight: block.isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontStyle: block.isItalic ? pw.FontStyle.italic : pw.FontStyle.normal,
          color: PdfColors.grey900,
        ),
      ),
    );
  }

  pw.Widget _renderBulletList(BulletListBlock block, PdfPageConfig config) {
    final nonEmpty =
        block.items.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (nonEmpty.isEmpty) return pw.SizedBox.shrink();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < nonEmpty.length; i++)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 3),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (block.checklist)
                  pw.Container(
                    width: 10,
                    height: 10,
                    margin: const pw.EdgeInsets.only(top: 2.5, right: 8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: config.pdfAccentColor,
                        width: 1.1,
                      ),
                      borderRadius: pw.BorderRadius.circular(2),
                    ),
                  )
                else if (block.ordered)
                  pw.Container(
                    width: 20,
                    margin: const pw.EdgeInsets.only(right: 4),
                    child: pw.Text(
                      '${i + 1}.',
                      style: pw.TextStyle(
                        fontSize: config.baseFontSize,
                        fontWeight: pw.FontWeight.bold,
                        color: config.pdfAccentColor,
                      ),
                    ),
                  )
                else
                  pw.Container(
                    width: 5.5,
                    height: 5.5,
                    margin: const pw.EdgeInsets.only(top: 5, right: 9, left: 3),
                    decoration: pw.BoxDecoration(
                      color: config.pdfAccentColor,
                      shape: pw.BoxShape.circle,
                    ),
                  ),
                pw.Expanded(
                  child: pw.Text(
                    nonEmpty[i],
                    style: pw.TextStyle(
                      fontSize: config.baseFontSize,
                      color: PdfColors.grey900,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  pw.Widget _renderImage(ImageBlock block, PdfPageConfig config) {
    final compressed = _compressionService.processImage(
      block.bytes,
      config.imageCompression,
    );
    final alignment = switch (block.align) {
      BlockTextAlign.left => pw.Alignment.centerLeft,
      BlockTextAlign.right => pw.Alignment.centerRight,
      _ => pw.Alignment.center,
    };

    pw.Widget imgWidget = pw.Image(
      pw.MemoryImage(compressed),
      height: block.maxHeight,
      fit: pw.BoxFit.contain,
    );
    if (block.roundedCorners) {
      imgWidget = pw.ClipRRect(
        horizontalRadius: 8,
        verticalRadius: 8,
        child: imgWidget,
      );
    }

    return pw.Align(
      alignment: alignment,
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          imgWidget,
          if (block.caption.trim().isNotEmpty) ...[
            pw.SizedBox(height: 5),
            pw.Text(
              block.caption.trim(),
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: config.baseFontSize - 1.5,
                fontStyle: pw.FontStyle.italic,
                color: PdfColors.grey700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _renderTable(TableBlock block, PdfPageConfig config) {
    if (block.headers.isEmpty && block.rows.isEmpty) {
      return pw.SizedBox.shrink();
    }
    return pw.TableHelper.fromTextArray(
      headers: block.headers,
      data: block.rows,
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
      headerDecoration: pw.BoxDecoration(color: config.pdfAccentColor),
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
        fontSize: config.baseFontSize - 0.5,
      ),
      cellStyle: pw.TextStyle(
        color: PdfColors.grey900,
        fontSize: config.baseFontSize - 0.5,
      ),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      oddRowDecoration:
          block.striped
              ? const pw.BoxDecoration(color: PdfColors.grey100)
              : null,
    );
  }

  pw.Widget _renderQrBarcode(QrBarcodeBlock block, PdfPageConfig config) {
    final payload =
        block.data.trim().isEmpty ? 'https://example.com' : block.data.trim();
    final barcode = _resolveBarcode(block.symbology);
    final isQr = block.symbology == BarcodeSymbology.qrCode;
    final alignment = switch (block.align) {
      BlockTextAlign.left => pw.Alignment.centerLeft,
      BlockTextAlign.right => pw.Alignment.centerRight,
      _ => pw.Alignment.center,
    };

    return pw.Align(
      alignment: alignment,
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        ),
        child: pw.Column(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.BarcodeWidget(
              barcode: barcode,
              data: payload,
              width: isQr ? block.size : block.size * 1.8,
              height: isQr ? block.size : block.size * 0.65,
              drawText: !isQr,
            ),
            if (block.label.trim().isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Text(
                block.label.trim(),
                style: pw.TextStyle(
                  fontSize: config.baseFontSize - 1.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  pw.Widget _renderCallout(CalloutBlock block, PdfPageConfig config) {
    final accent = PdfColor.fromInt(block.tone.accentHex);
    final bg = PdfColor.fromInt(block.tone.backgroundHex);

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: bg,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: accent, width: 0.9),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (block.title.trim().isNotEmpty)
            pw.Text(
              block.title.trim(),
              style: pw.TextStyle(
                fontSize: config.baseFontSize,
                fontWeight: pw.FontWeight.bold,
                color: accent,
              ),
            ),
          if (block.title.trim().isNotEmpty && block.text.trim().isNotEmpty)
            pw.SizedBox(height: 4),
          if (block.text.trim().isNotEmpty)
            pw.Text(
              block.text.trim(),
              style: pw.TextStyle(
                fontSize: config.baseFontSize - 0.5,
                color: PdfColors.grey800,
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _renderKeyValue(KeyValueBlock block, PdfPageConfig config) {
    final entries =
        block.entries
            .where(
              (e) => e.label.trim().isNotEmpty || e.value.trim().isNotEmpty,
            )
            .toList();
    if (entries.isEmpty) return pw.SizedBox.shrink();

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey50,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
      ),
      child: pw.Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 130,
                    child: pw.Text(
                      entries[i].label,
                      style: pw.TextStyle(
                        fontSize: config.baseFontSize - 0.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      entries[i].value,
                      style: pw.TextStyle(
                        fontSize: config.baseFontSize - 0.5,
                        color: PdfColors.grey900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i != entries.length - 1)
              pw.Divider(thickness: 0.4, color: PdfColors.grey200),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildImageChunkLayout(
    List<ImagePageEntry> chunk, {
    required int perPage,
    required bool coverFit,
    required PdfPageConfig config,
  }) {
    final fit = coverFit ? pw.BoxFit.cover : pw.BoxFit.contain;

    pw.Widget tile(ImagePageEntry item) {
      return pw.Container(
        margin: const pw.EdgeInsets.all(6),
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          borderRadius: pw.BorderRadius.circular(8),
          border:
              perPage > 1
                  ? pw.Border.all(color: PdfColors.grey300, width: 0.6)
                  : null,
        ),
        child: pw.Column(
          children: [
            pw.Expanded(
              child: pw.Center(
                child: pw.Image(pw.MemoryImage(item.bytes), fit: fit),
              ),
            ),
            if (item.caption.trim().isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Text(
                item.caption.trim(),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: config.baseFontSize - 1,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (perPage == 1 || chunk.length == 1) {
      return tile(chunk.first);
    }

    if (perPage == 2) {
      return pw.Column(
        children: [for (final item in chunk) pw.Expanded(child: tile(item))],
      );
    }

    return pw.Column(
      children: [
        pw.Expanded(
          child: pw.Row(
            children: [
              pw.Expanded(child: tile(chunk[0])),
              pw.Expanded(
                child: chunk.length > 1 ? tile(chunk[1]) : pw.SizedBox(),
              ),
            ],
          ),
        ),
        pw.Expanded(
          child: pw.Row(
            children: [
              pw.Expanded(
                child: chunk.length > 2 ? tile(chunk[2]) : pw.SizedBox(),
              ),
              pw.Expanded(
                child: chunk.length > 3 ? tile(chunk[3]) : pw.SizedBox(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Barcode _resolveBarcode(BarcodeSymbology symbology) {
    return switch (symbology) {
      BarcodeSymbology.qrCode => pw.Barcode.qrCode(),
      BarcodeSymbology.code128 => pw.Barcode.code128(),
      BarcodeSymbology.ean13 => pw.Barcode.ean13(),
      BarcodeSymbology.pdf417 => pw.Barcode.pdf417(),
    };
  }

  pw.TextAlign _mapAlign(BlockTextAlign align) {
    return switch (align) {
      BlockTextAlign.left => pw.TextAlign.left,
      BlockTextAlign.center => pw.TextAlign.center,
      BlockTextAlign.right => pw.TextAlign.right,
      BlockTextAlign.justify => pw.TextAlign.justify,
    };
  }

  Future<Uint8List> _finalizeBytes(
    Uint8List rawBytes,
    PdfPageConfig config,
    bool applyExportPassword,
  ) async {
    if (!applyExportPassword || !config.hasPassword) {
      return rawBytes;
    }
    return _toolsService.protectPdf(
      rawBytes,
      userPassword: config.exportPassword.trim(),
    );
  }
}
