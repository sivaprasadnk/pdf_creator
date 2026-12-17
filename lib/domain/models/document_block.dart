import 'dart:typed_data';

enum BlockTextAlign {
  left('Left'),
  center('Center'),
  right('Right'),
  justify('Justify');

  const BlockTextAlign(this.label);
  final String label;
}

enum HeadingLevel {
  h1('H1 • Title', 22.0),
  h2('H2 • Section', 17.0),
  h3('H3 • Subheading', 14.0);

  const HeadingLevel(this.label, this.fontSize);
  final String label;
  final double fontSize;
}

enum BarcodeSymbology {
  qrCode('QR Code'),
  code128('Code 128'),
  ean13('EAN-13 (12-13 digits)'),
  pdf417('PDF417');

  const BarcodeSymbology(this.label);
  final String label;
}

enum CalloutTone {
  info('Note / Info', 0xFF2563EB, 0xFFEFF6FF),
  success('Highlight / Tip', 0xFF059669, 0xFFECFDF5),
  warning('Important / Warning', 0xFFD97706, 0xFFFFFBEB),
  danger('Alert / Urgent', 0xFFDC2626, 0xFFFEF2F2);

  const CalloutTone(this.label, this.accentHex, this.backgroundHex);
  final String label;
  final int accentHex;
  final int backgroundHex;
}

sealed class DocumentBlock {
  const DocumentBlock({required this.id});

  final String id;

  String get typeLabel;

  DocumentBlock copyWithId(String newId);
}

class HeadingBlock extends DocumentBlock {
  const HeadingBlock({
    required super.id,
    this.text = '',
    this.level = HeadingLevel.h1,
    this.align = BlockTextAlign.left,
    this.useAccentColor = true,
    this.showUnderline = false,
  });

  final String text;
  final HeadingLevel level;
  final BlockTextAlign align;
  final bool useAccentColor;
  final bool showUnderline;

  @override
  String get typeLabel => 'Heading (${level.name.toUpperCase()})';

  HeadingBlock copyWith({
    String? id,
    String? text,
    HeadingLevel? level,
    BlockTextAlign? align,
    bool? useAccentColor,
    bool? showUnderline,
  }) {
    return HeadingBlock(
      id: id ?? this.id,
      text: text ?? this.text,
      level: level ?? this.level,
      align: align ?? this.align,
      useAccentColor: useAccentColor ?? this.useAccentColor,
      showUnderline: showUnderline ?? this.showUnderline,
    );
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class ParagraphBlock extends DocumentBlock {
  const ParagraphBlock({
    required super.id,
    this.text = '',
    this.align = BlockTextAlign.left,
    this.isBold = false,
    this.isItalic = false,
    this.fontSizeDelta = 0.0,
  });

  final String text;
  final BlockTextAlign align;
  final bool isBold;
  final bool isItalic;
  final double fontSizeDelta;

  @override
  String get typeLabel => 'Paragraph';

  ParagraphBlock copyWith({
    String? id,
    String? text,
    BlockTextAlign? align,
    bool? isBold,
    bool? isItalic,
    double? fontSizeDelta,
  }) {
    return ParagraphBlock(
      id: id ?? this.id,
      text: text ?? this.text,
      align: align ?? this.align,
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      fontSizeDelta: fontSizeDelta ?? this.fontSizeDelta,
    );
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class BulletListBlock extends DocumentBlock {
  const BulletListBlock({
    required super.id,
    this.items = const [''],
    this.ordered = false,
    this.checklist = false,
  });

  final List<String> items;
  final bool ordered;
  final bool checklist;

  @override
  String get typeLabel =>
      checklist ? 'Checklist' : (ordered ? 'Numbered List' : 'Bullet List');

  BulletListBlock copyWith({
    String? id,
    List<String>? items,
    bool? ordered,
    bool? checklist,
  }) {
    return BulletListBlock(
      id: id ?? this.id,
      items: items ?? this.items,
      ordered: ordered ?? this.ordered,
      checklist: checklist ?? this.checklist,
    );
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class ImageBlock extends DocumentBlock {
  const ImageBlock({
    required super.id,
    required this.bytes,
    this.caption = '',
    this.maxHeight = 260.0,
    this.roundedCorners = true,
    this.align = BlockTextAlign.center,
  });

  final Uint8List bytes;
  final String caption;
  final double maxHeight;
  final bool roundedCorners;
  final BlockTextAlign align;

  @override
  String get typeLabel => 'Image';

  ImageBlock copyWith({
    String? id,
    Uint8List? bytes,
    String? caption,
    double? maxHeight,
    bool? roundedCorners,
    BlockTextAlign? align,
  }) {
    return ImageBlock(
      id: id ?? this.id,
      bytes: bytes ?? this.bytes,
      caption: caption ?? this.caption,
      maxHeight: maxHeight ?? this.maxHeight,
      roundedCorners: roundedCorners ?? this.roundedCorners,
      align: align ?? this.align,
    );
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class TableBlock extends DocumentBlock {
  const TableBlock({
    required super.id,
    this.headers = const ['Item', 'Details', 'Value'],
    this.rows = const [
      ['Row 1', 'Description', '100'],
    ],
    this.striped = true,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final bool striped;

  @override
  String get typeLabel => 'Table';

  TableBlock copyWith({
    String? id,
    List<String>? headers,
    List<List<String>>? rows,
    bool? striped,
  }) {
    return TableBlock(
      id: id ?? this.id,
      headers: headers ?? this.headers,
      rows: rows ?? this.rows,
      striped: striped ?? this.striped,
    );
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class QrBarcodeBlock extends DocumentBlock {
  const QrBarcodeBlock({
    required super.id,
    this.data = 'https://example.com',
    this.label = '',
    this.symbology = BarcodeSymbology.qrCode,
    this.size = 110.0,
    this.align = BlockTextAlign.center,
  });

  final String data;
  final String label;
  final BarcodeSymbology symbology;
  final double size;
  final BlockTextAlign align;

  @override
  String get typeLabel => symbology.label;

  QrBarcodeBlock copyWith({
    String? id,
    String? data,
    String? label,
    BarcodeSymbology? symbology,
    double? size,
    BlockTextAlign? align,
  }) {
    return QrBarcodeBlock(
      id: id ?? this.id,
      data: data ?? this.data,
      label: label ?? this.label,
      symbology: symbology ?? this.symbology,
      size: size ?? this.size,
      align: align ?? this.align,
    );
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class CalloutBlock extends DocumentBlock {
  const CalloutBlock({
    required super.id,
    this.title = 'Summary',
    this.text = '',
    this.tone = CalloutTone.info,
  });

  final String title;
  final String text;
  final CalloutTone tone;

  @override
  String get typeLabel => 'Callout Box';

  CalloutBlock copyWith({
    String? id,
    String? title,
    String? text,
    CalloutTone? tone,
  }) {
    return CalloutBlock(
      id: id ?? this.id,
      title: title ?? this.title,
      text: text ?? this.text,
      tone: tone ?? this.tone,
    );
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class KeyValueEntry {
  const KeyValueEntry({required this.label, required this.value});

  final String label;
  final String value;

  KeyValueEntry copyWith({String? label, String? value}) {
    return KeyValueEntry(
      label: label ?? this.label,
      value: value ?? this.value,
    );
  }
}

class KeyValueBlock extends DocumentBlock {
  const KeyValueBlock({
    required super.id,
    this.entries = const [KeyValueEntry(label: 'Reference', value: '#001')],
  });

  final List<KeyValueEntry> entries;

  @override
  String get typeLabel => 'Metadata / Key-Value';

  KeyValueBlock copyWith({String? id, List<KeyValueEntry>? entries}) {
    return KeyValueBlock(id: id ?? this.id, entries: entries ?? this.entries);
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class DividerBlock extends DocumentBlock {
  const DividerBlock({
    required super.id,
    this.thickness = 1.0,
    this.verticalSpacing = 12.0,
  });

  final double thickness;
  final double verticalSpacing;

  @override
  String get typeLabel => 'Divider Line';

  DividerBlock copyWith({
    String? id,
    double? thickness,
    double? verticalSpacing,
  }) {
    return DividerBlock(
      id: id ?? this.id,
      thickness: thickness ?? this.thickness,
      verticalSpacing: verticalSpacing ?? this.verticalSpacing,
    );
  }

  @override
  DocumentBlock copyWithId(String newId) => copyWith(id: newId);
}

class PageBreakBlock extends DocumentBlock {
  const PageBreakBlock({required super.id});

  @override
  String get typeLabel => 'Page Break';

  @override
  DocumentBlock copyWithId(String newId) => PageBreakBlock(id: newId);
}
