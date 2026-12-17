import 'package:flutter/foundation.dart';
import 'package:pdf_creator/data/services/pdf_generator_service.dart';
import 'package:pdf_creator/domain/models/document_block.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';

class StudioViewModel extends ChangeNotifier {
  StudioViewModel({PdfGeneratorService? generatorService})
    : _generatorService = generatorService ?? PdfGeneratorService() {
    resetToStarterDocument();
  }

  final PdfGeneratorService _generatorService;
  int _idSeed = 0;

  String _title = 'Untitled Document';
  String get title => _title;

  PdfPageConfig _pageConfig = const PdfPageConfig();
  PdfPageConfig get pageConfig => _pageConfig;

  final List<DocumentBlock> _blocks = [];
  List<DocumentBlock> get blocks => List.unmodifiable(_blocks);

  String _nextId() =>
      'blk_${DateTime.now().microsecondsSinceEpoch}_${_idSeed++}';

  void resetToStarterDocument({PdfPageConfig? baseConfig}) {
    _title = 'New Document';
    if (baseConfig != null) {
      _pageConfig = baseConfig;
    }
    _blocks
      ..clear()
      ..addAll([
        HeadingBlock(
          id: _nextId(),
          text: 'Document Title',
          level: HeadingLevel.h1,
          showUnderline: true,
        ),
        ParagraphBlock(id: _nextId(), text: ''),
      ]);
    notifyListeners();
  }

  void resetToQuickListDocument({PdfPageConfig? baseConfig}) {
    _title = 'Checklist & Notes';
    if (baseConfig != null) {
      _pageConfig = baseConfig;
    }
    _blocks
      ..clear()
      ..addAll([
        HeadingBlock(
          id: _nextId(),
          text: 'Notes & List',
          level: HeadingLevel.h1,
        ),
        BulletListBlock(id: _nextId(), items: const ['', '']),
      ]);
    notifyListeners();
  }

  void loadDraft({
    required String title,
    required List<DocumentBlock> blocks,
    PdfPageConfig? config,
  }) {
    _title = title;
    if (config != null) {
      _pageConfig = config;
    }
    _blocks
      ..clear()
      ..addAll(blocks.map((b) => b.copyWithId(_nextId())));
    notifyListeners();
  }

  void updateTitle(String value) {
    _title = value;
    notifyListeners();
  }

  void updatePageConfig(PdfPageConfig config) {
    _pageConfig = config;
    notifyListeners();
  }

  void addHeading({HeadingLevel level = HeadingLevel.h2}) {
    _blocks.add(HeadingBlock(id: _nextId(), level: level));
    notifyListeners();
  }

  void addParagraph({String initialText = ''}) {
    _blocks.add(ParagraphBlock(id: _nextId(), text: initialText));
    notifyListeners();
  }

  void addBulletList({bool ordered = false, bool checklist = false}) {
    _blocks.add(
      BulletListBlock(
        id: _nextId(),
        items: const [''],
        ordered: ordered,
        checklist: checklist,
      ),
    );
    notifyListeners();
  }

  void addImages(List<Uint8List> imageBytesList) {
    for (final bytes in imageBytesList) {
      _blocks.add(ImageBlock(id: _nextId(), bytes: bytes));
    }
    notifyListeners();
  }

  void addTable() {
    _blocks.add(TableBlock(id: _nextId()));
    notifyListeners();
  }

  void addQrBarcode({BarcodeSymbology symbology = BarcodeSymbology.qrCode}) {
    _blocks.add(QrBarcodeBlock(id: _nextId(), symbology: symbology));
    notifyListeners();
  }

  void addCallout() {
    _blocks.add(CalloutBlock(id: _nextId()));
    notifyListeners();
  }

  void addKeyValue() {
    _blocks.add(KeyValueBlock(id: _nextId()));
    notifyListeners();
  }

  void addDivider() {
    _blocks.add(DividerBlock(id: _nextId()));
    notifyListeners();
  }

  void addPageBreak() {
    _blocks.add(PageBreakBlock(id: _nextId()));
    notifyListeners();
  }

  void updateBlock(String id, DocumentBlock updated) {
    final idx = _blocks.indexWhere((b) => b.id == id);
    if (idx == -1) return;
    _blocks[idx] = updated;
    notifyListeners();
  }

  void duplicateBlock(String id) {
    final idx = _blocks.indexWhere((b) => b.id == id);
    if (idx == -1) return;
    _blocks.insert(idx + 1, _blocks[idx].copyWithId(_nextId()));
    notifyListeners();
  }

  ({int index, DocumentBlock block})? removeBlock(String id) {
    final idx = _blocks.indexWhere((b) => b.id == id);
    if (idx == -1) return null;
    final removed = _blocks.removeAt(idx);
    notifyListeners();
    return (index: idx, block: removed);
  }

  void restoreBlock(int index, DocumentBlock block) {
    final clamped = index.clamp(0, _blocks.length);
    _blocks.insert(clamped, block);
    notifyListeners();
  }

  void reorderBlocks(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    if (oldIndex < 0 ||
        oldIndex >= _blocks.length ||
        newIndex < 0 ||
        newIndex >= _blocks.length) {
      return;
    }
    final moved = _blocks.removeAt(oldIndex);
    _blocks.insert(newIndex, moved);
    notifyListeners();
  }

  Future<Uint8List> buildPdfBytes({bool applyExportPassword = true}) {
    return _generatorService.generateStudioDocument(
      title: _title,
      blocks: _blocks,
      config: _pageConfig,
      applyExportPassword: applyExportPassword,
    );
  }
}
