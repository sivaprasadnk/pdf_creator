import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';

enum PdfPaperSize {
  a4('A4', '210 × 297 mm'),
  letter('US Letter', '8.5 × 11 in'),
  legal('US Legal', '8.5 × 14 in'),
  a5('A5', '148 × 210 mm');

  const PdfPaperSize(this.label, this.dimensionsLabel);
  final String label;
  final String dimensionsLabel;

  PdfPageFormat get baseFormat => switch (this) {
    PdfPaperSize.a4 => PdfPageFormat.a4,
    PdfPaperSize.letter => PdfPageFormat.letter,
    PdfPaperSize.legal => PdfPageFormat.legal,
    PdfPaperSize.a5 => PdfPageFormat.a5,
  };
}

enum PdfOrientationMode {
  portrait('Portrait'),
  landscape('Landscape');

  const PdfOrientationMode(this.label);
  final String label;
}

enum ImageCompressionPreset {
  compact('Compact', 'Smaller file size (max 900px, 55% JPEG)', 900, 55),
  balanced('Balanced', 'Recommended (max 1400px, 75% JPEG)', 1400, 75),
  high('High Quality', 'Sharp images (max 2200px, 90% JPEG)', 2200, 90),
  original('Original', 'No compression or resizing', 0, 100);

  const ImageCompressionPreset(
    this.label,
    this.description,
    this.maxDimension,
    this.jpegQuality,
  );

  final String label;
  final String description;
  final int maxDimension;
  final int jpegQuality;
}

enum PdfFontChoice {
  openSans('Open Sans', 'Clean modern sans-serif'),
  arvo('Arvo Serif', 'Editorial slab serif'),
  helvetica('Helvetica', 'Classic standard sans'),
  times('Times Roman', 'Traditional formal serif'),
  courier('Courier Mono', 'Technical monospace');

  const PdfFontChoice(this.label, this.description);
  final String label;
  final String description;
}

class PdfPageConfig {
  const PdfPageConfig({
    this.paperSize = PdfPaperSize.a4,
    this.orientation = PdfOrientationMode.portrait,
    this.marginPoints = 32.0,
    this.fontChoice = PdfFontChoice.openSans,
    this.baseFontSize = 11.5,
    this.accentColorValue = 0xFF4F46E5,
    this.showPageBorder = false,
    this.showPageNumbers = true,
    this.headerText = '',
    this.footerText = '',
    this.watermarkText = '',
    this.watermarkImageBytes,
    this.watermarkOpacity = 0.14,
    this.imageCompression = ImageCompressionPreset.balanced,
    this.exportPassword = '',
  });

  final PdfPaperSize paperSize;
  final PdfOrientationMode orientation;
  final double marginPoints;
  final PdfFontChoice fontChoice;
  final double baseFontSize;
  final int accentColorValue;
  final bool showPageBorder;
  final bool showPageNumbers;
  final String headerText;
  final String footerText;
  final String watermarkText;
  final Uint8List? watermarkImageBytes;
  final double watermarkOpacity;
  final ImageCompressionPreset imageCompression;
  final String exportPassword;

  PdfPageFormat get resolvedPageFormat {
    final base = paperSize.baseFormat;
    return orientation == PdfOrientationMode.landscape
        ? base.landscape
        : base.portrait;
  }

  PdfColor get pdfAccentColor => PdfColor.fromInt(accentColorValue);

  bool get hasWatermark =>
      watermarkText.trim().isNotEmpty ||
      (watermarkImageBytes != null && watermarkImageBytes!.isNotEmpty);

  bool get hasPassword => exportPassword.trim().isNotEmpty;

  String get summaryLabel =>
      '${paperSize.label} • ${orientation.label} • ${marginPoints.round()}pt margin';

  PdfPageConfig copyWith({
    PdfPaperSize? paperSize,
    PdfOrientationMode? orientation,
    double? marginPoints,
    PdfFontChoice? fontChoice,
    double? baseFontSize,
    int? accentColorValue,
    bool? showPageBorder,
    bool? showPageNumbers,
    String? headerText,
    String? footerText,
    String? watermarkText,
    Uint8List? watermarkImageBytes,
    bool clearWatermarkImage = false,
    double? watermarkOpacity,
    ImageCompressionPreset? imageCompression,
    String? exportPassword,
  }) {
    return PdfPageConfig(
      paperSize: paperSize ?? this.paperSize,
      orientation: orientation ?? this.orientation,
      marginPoints: marginPoints ?? this.marginPoints,
      fontChoice: fontChoice ?? this.fontChoice,
      baseFontSize: baseFontSize ?? this.baseFontSize,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      showPageBorder: showPageBorder ?? this.showPageBorder,
      showPageNumbers: showPageNumbers ?? this.showPageNumbers,
      headerText: headerText ?? this.headerText,
      footerText: footerText ?? this.footerText,
      watermarkText: watermarkText ?? this.watermarkText,
      watermarkImageBytes:
          clearWatermarkImage
              ? null
              : (watermarkImageBytes ?? this.watermarkImageBytes),
      watermarkOpacity: watermarkOpacity ?? this.watermarkOpacity,
      imageCompression: imageCompression ?? this.imageCompression,
      exportPassword: exportPassword ?? this.exportPassword,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'paperSize': paperSize.name,
      'orientation': orientation.name,
      'marginPoints': marginPoints,
      'fontChoice': fontChoice.name,
      'baseFontSize': baseFontSize,
      'accentColorValue': accentColorValue,
      'showPageBorder': showPageBorder,
      'showPageNumbers': showPageNumbers,
      'headerText': headerText,
      'footerText': footerText,
      'watermarkText': watermarkText,
      'watermarkOpacity': watermarkOpacity,
      'imageCompression': imageCompression.name,
    };
  }

  String toJson() => jsonEncode(toMap());

  factory PdfPageConfig.fromJson(String source) {
    final map = jsonDecode(source) as Map<String, dynamic>;
    return PdfPageConfig(
      paperSize: PdfPaperSize.values.firstWhere(
        (e) => e.name == map['paperSize'],
        orElse: () => PdfPaperSize.a4,
      ),
      orientation: PdfOrientationMode.values.firstWhere(
        (e) => e.name == map['orientation'],
        orElse: () => PdfOrientationMode.portrait,
      ),
      marginPoints: (map['marginPoints'] as num?)?.toDouble() ?? 32.0,
      fontChoice: PdfFontChoice.values.firstWhere(
        (e) => e.name == map['fontChoice'],
        orElse: () => PdfFontChoice.openSans,
      ),
      baseFontSize: (map['baseFontSize'] as num?)?.toDouble() ?? 11.5,
      accentColorValue:
          (map['accentColorValue'] as num?)?.toInt() ?? 0xFF4F46E5,
      showPageBorder: map['showPageBorder'] as bool? ?? false,
      showPageNumbers: map['showPageNumbers'] as bool? ?? true,
      headerText: map['headerText'] as String? ?? '',
      footerText: map['footerText'] as String? ?? '',
      watermarkText: map['watermarkText'] as String? ?? '',
      watermarkOpacity: (map['watermarkOpacity'] as num?)?.toDouble() ?? 0.14,
      imageCompression: ImageCompressionPreset.values.firstWhere(
        (e) => e.name == map['imageCompression'],
        orElse: () => ImageCompressionPreset.balanced,
      ),
    );
  }
}
