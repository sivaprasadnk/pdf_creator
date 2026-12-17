import 'package:flutter/material.dart';
import 'package:pdf_creator/data/repositories/document_repository.dart';
import 'package:pdf_creator/ui/core/app_theme.dart';
import 'package:pdf_creator/ui/core/widgets/snowfall_overlay.dart';
import 'package:pdf_creator/ui/features/shell/app_shell_screen.dart';
import 'package:pdf_creator/ui/view_models/app_settings_view_model.dart';
import 'package:pdf_creator/ui/view_models/library_view_model.dart';
import 'package:pdf_creator/ui/view_models/studio_view_model.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = DocumentRepository();
  final settingsVm = AppSettingsViewModel(repository: repository);
  final libraryVm = LibraryViewModel(repository: repository);

  await settingsVm.initialize();
  await libraryVm.refresh();

  runApp(
    PdfStudioApp(
      repository: repository,
      settingsViewModel: settingsVm,
      libraryViewModel: libraryVm,
    ),
  );
}

class PdfStudioApp extends StatelessWidget {
  const PdfStudioApp({
    super.key,
    required this.repository,
    required this.settingsViewModel,
    required this.libraryViewModel,
    this.studioViewModel,
  });

  final DocumentRepository repository;
  final AppSettingsViewModel settingsViewModel;
  final LibraryViewModel libraryViewModel;
  final StudioViewModel? studioViewModel;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DocumentRepository>.value(value: repository),
        ChangeNotifierProvider<AppSettingsViewModel>.value(
          value: settingsViewModel,
        ),
        ChangeNotifierProvider<LibraryViewModel>.value(value: libraryViewModel),
        ChangeNotifierProvider<StudioViewModel>(
          create: (_) => studioViewModel ?? StudioViewModel(),
        ),
      ],
      child: Consumer<AppSettingsViewModel>(
        builder: (context, settings, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: AppConstants.appName,
            theme:
                settings.xmasSnowEnabled
                    ? AppTheme.xmas(Brightness.light)
                    : AppTheme.light(),
            darkTheme:
                settings.xmasSnowEnabled
                    ? AppTheme.xmas(Brightness.dark)
                    : AppTheme.dark(),
            themeMode: settings.themeMode,
            builder: (context, child) {
              return SnowfallOverlay(
                enabled: settings.xmasSnowEnabled,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const AppShellScreen(),
          );
        },
      ),
    );
  }
}
