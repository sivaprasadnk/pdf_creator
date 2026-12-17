import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdf_creator/data/repositories/document_repository.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';

class AppSettingsViewModel extends ChangeNotifier {
  AppSettingsViewModel({required DocumentRepository repository})
    : _repository = repository;

  final DocumentRepository _repository;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  bool _xmasSnowEnabled = false;
  bool get xmasSnowEnabled => _xmasSnowEnabled;

  PdfPageConfig _defaultPageConfig = const PdfPageConfig();
  PdfPageConfig get defaultPageConfig => _defaultPageConfig;

  String _appVersion = '2.0.0';
  String get appVersion => _appVersion;

  Future<void> initialize() async {
    _themeMode = await _repository.loadThemeMode();
    _xmasSnowEnabled = await _repository.loadXmasSnowEnabled();
    _defaultPageConfig = await _repository.loadDefaultPageConfig();
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) {
        _appVersion =
            info.buildNumber.isNotEmpty
                ? '${info.version} (${info.buildNumber})'
                : info.version;
      }
    } catch (_) {
      // Safe fallback in unit/widget test environments.
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _repository.saveThemeMode(mode);
  }

  void cycleThemeMode() {
    final next = switch (_themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    setThemeMode(next);
  }

  Future<void> setXmasSnowEnabled(bool enabled) async {
    if (_xmasSnowEnabled == enabled) return;
    _xmasSnowEnabled = enabled;
    notifyListeners();
    await _repository.saveXmasSnowEnabled(enabled);
  }

  Future<void> toggleXmasSnow() => setXmasSnowEnabled(!_xmasSnowEnabled);

  Future<void> updateDefaultPageConfig(PdfPageConfig config) async {
    _defaultPageConfig = config;
    notifyListeners();
    await _repository.saveDefaultPageConfig(config);
  }
}
