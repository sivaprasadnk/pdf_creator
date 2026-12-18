import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

class PdfFirstPageThumbnail extends StatefulWidget {
  const PdfFirstPageThumbnail({
    super.key,
    required this.filePath,
    this.borderRadius = 12,
  });

  final String filePath;
  final double borderRadius;

  static final Map<String, Uint8List?> _thumbnailCache = {};

  static void invalidate(String path) {
    _thumbnailCache.remove(path);
  }

  @override
  State<PdfFirstPageThumbnail> createState() => _PdfFirstPageThumbnailState();
}

class _PdfFirstPageThumbnailState extends State<PdfFirstPageThumbnail> {
  Future<Uint8List?>? _future;

  @override
  void initState() {
    super.initState();
    _future = _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant PdfFirstPageThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filePath != widget.filePath) {
      _future = _loadThumbnail();
    }
  }

  Future<Uint8List?> _loadThumbnail() async {
    if (PdfFirstPageThumbnail._thumbnailCache.containsKey(widget.filePath)) {
      return PdfFirstPageThumbnail._thumbnailCache[widget.filePath];
    }
    try {
      final file = File(widget.filePath);
      if (!file.existsSync()) return null;
      final bytes = await file.readAsBytes();
      await for (final page in Printing.raster(
        bytes,
        pages: const [0],
        dpi: 72,
      )) {
        final png = await page.toPng();
        if (PdfFirstPageThumbnail._thumbnailCache.length > 40) {
          PdfFirstPageThumbnail._thumbnailCache.clear();
        }
        PdfFirstPageThumbnail._thumbnailCache[widget.filePath] = png;
        return png;
      }
    } catch (_) {
      PdfFirstPageThumbnail._thumbnailCache[widget.filePath] = null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Container(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        child: FutureBuilder<Uint8List?>(
          future: _future,
          builder: (context, snapshot) {
            final png = snapshot.data;
            if (png != null && png.isNotEmpty) {
              return ColoredBox(
                color: Colors.white,
                child: Image.memory(
                  png,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  width: double.infinity,
                  height: double.infinity,
                ),
              );
            }
            return Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: Color(0xFFDC2626),
                  size: 30,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
