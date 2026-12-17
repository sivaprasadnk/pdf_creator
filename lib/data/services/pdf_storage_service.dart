import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf_creator/domain/models/saved_pdf_document.dart';

class PdfStorageService {
  PdfStorageService({Directory? overrideDirectory})
    : _overrideDirectory = overrideDirectory;

  final Directory? _overrideDirectory;

  Future<Directory> getPrimaryStorageDirectory() async {
    if (_overrideDirectory != null) {
      if (!_overrideDirectory.existsSync()) {
        await _overrideDirectory.create(recursive: true);
      }
      return _overrideDirectory;
    }

    if (Platform.isAndroid) {
      try {
        final ext = await getExternalStorageDirectory();
        if (ext != null) {
          if (!ext.existsSync()) {
            await ext.create(recursive: true);
          }
          return ext;
        }
      } catch (_) {
        // Fall through to application documents directory.
      }
    }

    final appDocs = await getApplicationDocumentsDirectory();
    final pdfFolder = Directory(p.join(appDocs.path, 'pdf_creator_docs'));
    if (!pdfFolder.existsSync()) {
      await pdfFolder.create(recursive: true);
    }
    return pdfFolder;
  }

  Future<List<Directory>> _getSearchDirectories() async {
    if (_overrideDirectory != null) {
      return [await getPrimaryStorageDirectory()];
    }
    final dirs = <String, Directory>{};
    final primary = await getPrimaryStorageDirectory();
    dirs[p.canonicalize(primary.path)] = primary;

    try {
      final appDocs = await getApplicationDocumentsDirectory();
      final sub = Directory(p.join(appDocs.path, 'pdf_creator_docs'));
      if (sub.existsSync()) {
        dirs[p.canonicalize(sub.path)] = sub;
      }
    } catch (_) {}

    if (Platform.isAndroid) {
      try {
        final ext = await getExternalStorageDirectory();
        if (ext != null && ext.existsSync()) {
          dirs[p.canonicalize(ext.path)] = ext;
        }
      } catch (_) {}
    }

    return dirs.values.toList();
  }

  Future<List<SavedPdfDocument>> listSavedDocuments({
    Set<String> favoritePaths = const {},
  }) async {
    final directories = await _getSearchDirectories();
    final results = <SavedPdfDocument>[];

    for (final dir in directories) {
      if (!dir.existsSync()) continue;
      final entities = dir.listSync();
      for (final entity in entities) {
        if (entity is! File) continue;
        if (p.extension(entity.path).toLowerCase() != '.pdf') continue;

        final stat = await entity.stat();
        final stem = p.basenameWithoutExtension(entity.path);
        final modified = _extractLegacyEpochOrModified(stem, stat.modified);

        results.add(
          SavedPdfDocument(
            name: p.basename(entity.path),
            path: entity.path,
            sizeBytes: stat.size,
            modifiedAt: modified,
            isFavorite: favoritePaths.contains(entity.path),
          ),
        );
      }
    }

    results.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return results;
  }

  Future<SavedPdfDocument> savePdfBytes({
    required Uint8List bytes,
    required String suggestedName,
  }) async {
    final dir = await getPrimaryStorageDirectory();
    final cleanStem = sanitizeFileStem(suggestedName);
    final targetPath = _resolveUniqueFilePath(dir.path, cleanStem);
    final file = File(targetPath);
    await file.writeAsBytes(bytes, flush: true);
    final stat = await file.stat();

    return SavedPdfDocument(
      name: p.basename(file.path),
      path: file.path,
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
    );
  }

  Future<SavedPdfDocument> renameDocument({
    required String existingPath,
    required String newName,
    bool isFavorite = false,
  }) async {
    final source = File(existingPath);
    final parentDir = p.dirname(existingPath);
    final cleanStem = sanitizeFileStem(newName);
    final desiredPath = p.join(parentDir, '$cleanStem.pdf');
    if (p.canonicalize(desiredPath) == p.canonicalize(existingPath)) {
      final stat = await source.stat();
      return SavedPdfDocument(
        name: p.basename(source.path),
        path: source.path,
        sizeBytes: stat.size,
        modifiedAt: stat.modified,
        isFavorite: isFavorite,
      );
    }

    final targetPath = _resolveUniqueFilePath(parentDir, cleanStem);
    final renamed = await source.rename(targetPath);
    final stat = await renamed.stat();

    return SavedPdfDocument(
      name: p.basename(renamed.path),
      path: renamed.path,
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
      isFavorite: isFavorite,
    );
  }

  Future<SavedPdfDocument> duplicateDocument(String existingPath) async {
    final source = File(existingPath);
    final bytes = await source.readAsBytes();
    final stem = p.basenameWithoutExtension(existingPath);
    return savePdfBytes(bytes: bytes, suggestedName: '${stem}_copy');
  }

  Future<void> deleteDocuments(Iterable<String> paths) async {
    for (final filePath in paths) {
      final file = File(filePath);
      if (file.existsSync()) {
        await file.delete();
      }
    }
  }

  String sanitizeFileStem(String rawName) {
    var trimmed = rawName.trim();
    if (p.extension(trimmed).toLowerCase() == '.pdf') {
      trimmed = p.withoutExtension(trimmed);
    }
    final cleaned =
        trimmed
            .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
    if (cleaned.isEmpty) {
      return 'Document_${DateTime.now().millisecondsSinceEpoch}';
    }
    return cleaned;
  }

  String _resolveUniqueFilePath(String directoryPath, String stem) {
    var candidate = p.join(directoryPath, '$stem.pdf');
    var counter = 1;
    while (File(candidate).existsSync()) {
      candidate = p.join(directoryPath, '${stem}_$counter.pdf');
      counter++;
    }
    return candidate;
  }

  DateTime _extractLegacyEpochOrModified(String stem, DateTime fallback) {
    if (stem.startsWith('Doc_')) {
      final suffix = stem.substring(4);
      final parsed = int.tryParse(suffix);
      if (parsed != null && parsed > 1000000000000) {
        return DateTime.fromMillisecondsSinceEpoch(parsed);
      }
    }
    return fallback;
  }
}
