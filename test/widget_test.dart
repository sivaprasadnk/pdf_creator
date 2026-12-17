import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_creator/data/repositories/document_repository.dart';
import 'package:pdf_creator/data/services/pdf_storage_service.dart';
import 'package:pdf_creator/main.dart';
import 'package:pdf_creator/ui/core/widgets/snowfall_overlay.dart';
import 'package:pdf_creator/ui/features/quick_creators/qr_creator_screen.dart';
import 'package:pdf_creator/ui/view_models/app_settings_view_model.dart';
import 'package:pdf_creator/ui/view_models/library_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  late DocumentRepository repository;
  late AppSettingsViewModel settingsVm;
  late LibraryViewModel libraryVm;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('pdf_widget_test_');
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    repository = DocumentRepository(
      storageService: PdfStorageService(overrideDirectory: tempDir),
      preferences: prefs,
    );
    settingsVm = AppSettingsViewModel(repository: repository);
    libraryVm = LibraryViewModel(repository: repository);
    await settingsVm.initialize();
    await libraryVm.refresh();
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
    'navigates across Create, Templates, PDF Tools, and Library tabs and opens Document Studio',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        PdfStudioApp(
          repository: repository,
          settingsViewModel: settingsVm,
          libraryViewModel: libraryVm,
        ),
      );
      await tester.pumpAndSettle();

      // Verify Create Hub renders
      expect(find.text('PDF Studio'), findsOneWidget);
      expect(find.text('Build Rich Multi-Block PDFs'), findsOneWidget);
      expect(find.text('Quick Creators'), findsOneWidget);

      // Switch to Templates tab
      await tester.tap(find.text('Templates'));
      await tester.pumpAndSettle();
      expect(find.text('Ready-to-Use Templates'), findsOneWidget);
      expect(find.text('Invoice'), findsOneWidget);

      // Switch to PDF Tools tab
      await tester.tap(find.text('PDF Tools'));
      await tester.pumpAndSettle();
      expect(find.text('PDF Power Tools'), findsOneWidget);
      expect(find.text('Merge PDFs'), findsOneWidget);
      expect(find.text('Password Protect & Unlock'), findsOneWidget);

      // Switch to Library tab
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('Your PDF Library is Empty'), findsOneWidget);

      // Toggle theme mode via top app bar button
      expect(settingsVm.themeMode, ThemeMode.system);
      await tester.tap(find.byIcon(Icons.brightness_auto_rounded));
      await tester.pumpAndSettle();
      expect(settingsVm.themeMode, ThemeMode.light);

      // Launch Document Studio via FAB
      await tester.tap(find.text('New PDF'));
      await tester.pumpAndSettle();
      expect(find.text('Document Studio'), findsOneWidget);
      expect(find.text('Export PDF'), findsOneWidget);
    },
  );

  testWidgets(
    'toggles Xmas snow falling theme, persists preference, and updates QR creator',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        PdfStudioApp(
          repository: repository,
          settingsViewModel: settingsVm,
          libraryViewModel: libraryVm,
        ),
      );
      await tester.pumpAndSettle();

      expect(settingsVm.xmasSnowEnabled, isFalse);
      expect(find.byType(SnowfallOverlay), findsOneWidget);

      // Enable Xmas Snow Theme from AppBar snowflake button
      await tester.tap(find.byIcon(Icons.ac_unit_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(settingsVm.xmasSnowEnabled, isTrue);
      expect(await repository.loadXmasSnowEnabled(), isTrue);

      // Open QR Creator screen directly and verify Xmas Snow Edition UI
      await tester.pumpWidget(
        ChangeNotifierProvider<AppSettingsViewModel>.value(
          value: settingsVm,
          child: const MaterialApp(home: QrCreatorScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('Xmas Snow Edition'), findsOneWidget);
      expect(find.text('Holiday Greeting'), findsOneWidget);

      // Tap Holiday Greeting preset and verify payload updates
      await tester.ensureVisible(find.text('Holiday Greeting'));
      await tester.tap(find.text('Holiday Greeting'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text("Season's Greetings!"),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text("Season's Greetings!"), findsOneWidget);

      // Toggle off from QR Creator AppBar
      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.ac_unit_rounded),
        ),
      );
      await tester.pump();
      expect(settingsVm.xmasSnowEnabled, isFalse);
      expect(find.text('Xmas Snow Edition'), findsNothing);
    },
  );
}
