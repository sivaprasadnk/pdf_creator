import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:pdf_creator/data/repositories/document_repository.dart';
import 'package:pdf_creator/domain/models/saved_pdf_document.dart';

enum LibrarySortMode {
  newest('Newest First'),
  oldest('Oldest First'),
  nameAsc('Name (A–Z)'),
  sizeDesc('Largest First');

  const LibrarySortMode(this.label);
  final String label;
}

class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel({required DocumentRepository repository})
    : _repository = repository;

  final DocumentRepository _repository;

  List<SavedPdfDocument> _allDocuments = const [];
  List<SavedPdfDocument> get allDocuments => _allDocuments;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isGridView = true;
  bool get isGridView => _isGridView;

  bool _favoritesOnly = false;
  bool get favoritesOnly => _favoritesOnly;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  LibrarySortMode _sortMode = LibrarySortMode.newest;
  LibrarySortMode get sortMode => _sortMode;

  final Set<String> _selectedPaths = {};
  Set<String> get selectedPaths => Set.unmodifiable(_selectedPaths);
  bool get isSelectionMode => _selectedPaths.isNotEmpty;

  List<SavedPdfDocument> get recentDocuments =>
      _allDocuments.take(5).toList(growable: false);

  int get totalBytes =>
      _allDocuments.fold(0, (sum, doc) => sum + doc.sizeBytes);

  List<SavedPdfDocument> get filteredDocuments {
    final q = _searchQuery.trim().toLowerCase();
    final filtered =
        _allDocuments.where((doc) {
          if (_favoritesOnly && !doc.isFavorite) return false;
          if (q.isNotEmpty && !doc.name.toLowerCase().contains(q)) {
            return false;
          }
          return true;
        }).toList();

    switch (_sortMode) {
      case LibrarySortMode.newest:
        filtered.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
      case LibrarySortMode.oldest:
        filtered.sort((a, b) => a.modifiedAt.compareTo(b.modifiedAt));
      case LibrarySortMode.nameAsc:
        filtered.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case LibrarySortMode.sizeDesc:
        filtered.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    }

    return filtered;
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();
    try {
      _allDocuments = await _repository.loadDocuments();
      final validPaths = _allDocuments.map((e) => e.path).toSet();
      _selectedPaths.removeWhere((p) => !validPaths.contains(p));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<SavedPdfDocument> savePdf({
    required Uint8List bytes,
    required String suggestedName,
  }) async {
    final saved = await _repository.saveDocument(
      bytes: bytes,
      suggestedName: suggestedName,
    );
    await refresh();
    return saved;
  }

  Future<SavedPdfDocument> importExternalFile(String externalPath) async {
    final file = File(externalPath);
    final bytes = await file.readAsBytes();
    final name =
        file.uri.pathSegments.isNotEmpty
            ? file.uri.pathSegments.last
            : 'Imported.pdf';
    return savePdf(bytes: bytes, suggestedName: name);
  }

  Future<SavedPdfDocument> renameDocument(
    SavedPdfDocument document,
    String newName,
  ) async {
    final updated = await _repository.renameDocument(
      document: document,
      newName: newName,
    );
    await refresh();
    return updated;
  }

  Future<SavedPdfDocument> duplicateDocument(SavedPdfDocument document) async {
    final copy = await _repository.duplicateDocument(document);
    await refresh();
    return copy;
  }

  Future<void> deleteDocument(SavedPdfDocument document) async {
    await _repository.deleteDocuments([document.path]);
    _selectedPaths.remove(document.path);
    await refresh();
  }

  Future<void> deleteSelected() async {
    if (_selectedPaths.isEmpty) return;
    await _repository.deleteDocuments(_selectedPaths.toList());
    _selectedPaths.clear();
    await refresh();
  }

  Future<void> toggleFavorite(SavedPdfDocument document) async {
    final nowFav = await _repository.toggleFavorite(document.path);
    _allDocuments = [
      for (final item in _allDocuments)
        if (item.path == document.path)
          item.copyWith(isFavorite: nowFav)
        else
          item,
    ];
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSortMode(LibrarySortMode mode) {
    _sortMode = mode;
    notifyListeners();
  }

  void toggleViewMode() {
    _isGridView = !_isGridView;
    notifyListeners();
  }

  void toggleFavoritesOnly() {
    _favoritesOnly = !_favoritesOnly;
    notifyListeners();
  }

  void toggleSelection(String path) {
    if (!_selectedPaths.add(path)) {
      _selectedPaths.remove(path);
    }
    notifyListeners();
  }

  void selectAllVisible() {
    final visible = filteredDocuments;
    if (_selectedPaths.length == visible.length) {
      _selectedPaths.clear();
    } else {
      _selectedPaths
        ..clear()
        ..addAll(visible.map((e) => e.path));
    }
    notifyListeners();
  }

  void clearSelection() {
    if (_selectedPaths.isEmpty) return;
    _selectedPaths.clear();
    notifyListeners();
  }
}
