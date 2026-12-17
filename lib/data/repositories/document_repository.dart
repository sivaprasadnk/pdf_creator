import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf_creator/data/services/pdf_storage_service.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';
import 'package:pdf_creator/domain/models/saved_pdf_document.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DocumentRepository {
  DocumentRepository({
    PdfStorageService? storageService,
    SharedPreferences? preferences,
  }) : _storageService = storageService ?? PdfStorageService(),
       _preferences = preferences;

  static const _favoritesKey = 'favorite_pdf_paths_v2';
  static const _themeModeKey = 'app_theme_mode_v2';
  static const _xmasSnowKey = 'app_xmas_snow_theme_v1';
  static const _defaultConfigKey = 'default_pdf_page_config_v2';

  final PdfStorageService _storageService;
  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<List<SavedPdfDocument>> loadDocuments() async {
    final prefs = await _prefs();
    final favorites = (prefs.getStringList(_favoritesKey) ?? const []).toSet();
    return _storageService.listSavedDocuments(favoritePaths: favorites);
  }

  Future<SavedPdfDocument> saveDocument({
    required Uint8List bytes,
    required String suggestedName,
  }) {
    return _storageService.savePdfBytes(
      bytes: bytes,
      suggestedName: suggestedName,
    );
  }

  Future<SavedPdfDocument> renameDocument({
    required SavedPdfDocument document,
    required String newName,
  }) async {
    final prefs = await _prefs();
    final favorites = (prefs.getStringList(_favoritesKey) ?? const []).toSet();
    final wasFav = favorites.remove(document.path);

    final renamed = await _storageService.renameDocument(
      existingPath: document.path,
      newName: newName,
      isFavorite: wasFav,
    );

    if (wasFav) {
      favorites.add(renamed.path);
      await prefs.setStringList(_favoritesKey, favorites.toList());
    }
    return renamed;
  }

  Future<SavedPdfDocument> duplicateDocument(SavedPdfDocument document) {
    return _storageService.duplicateDocument(document.path);
  }

  Future<void> deleteDocuments(Iterable<String> paths) async {
    final prefs = await _prefs();
    final favorites = (prefs.getStringList(_favoritesKey) ?? const []).toSet();
    final beforeCount = favorites.length;
    favorites.removeAll(paths.toSet());
    await _storageService.deleteDocuments(paths);
    if (favorites.length != beforeCount) {
      await prefs.setStringList(_favoritesKey, favorites.toList());
    }
  }

  Future<bool> toggleFavorite(String path) async {
    final prefs = await _prefs();
    final favorites = (prefs.getStringList(_favoritesKey) ?? const []).toSet();
    final nowFavorite = !favorites.contains(path);
    if (nowFavorite) {
      favorites.add(path);
    } else {
      favorites.remove(path);
    }
    await prefs.setStringList(_favoritesKey, favorites.toList());
    return nowFavorite;
  }

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_themeModeKey);
    return ThemeMode.values.firstWhere(
      (m) => m.name == raw,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await _prefs();
    await prefs.setString(_themeModeKey, mode.name);
  }

  Future<bool> loadXmasSnowEnabled() async {
    final prefs = await _prefs();
    return prefs.getBool(_xmasSnowKey) ?? false;
  }

  Future<void> saveXmasSnowEnabled(bool enabled) async {
    final prefs = await _prefs();
    await prefs.setBool(_xmasSnowKey, enabled);
  }

  Future<PdfPageConfig> loadDefaultPageConfig() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_defaultConfigKey);
    if (raw == null || raw.isEmpty) return const PdfPageConfig();
    try {
      return PdfPageConfig.fromJson(raw);
    } catch (_) {
      return const PdfPageConfig();
    }
  }

  Future<void> saveDefaultPageConfig(PdfPageConfig config) async {
    final prefs = await _prefs();
    await prefs.setString(_defaultConfigKey, config.toJson());
  }
}
