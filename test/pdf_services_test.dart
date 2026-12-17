import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_creator/data/repositories/document_repository.dart';
import 'package:pdf_creator/data/services/pdf_generator_service.dart';
import 'package:pdf_creator/data/services/pdf_storage_service.dart';
import 'package:pdf_creator/data/services/pdf_tools_service.dart';
import 'package:pdf_creator/domain/models/document_block.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';
import 'package:pdf_creator/domain/models/pdf_template_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PdfGeneratorService & PdfToolsService', () {
    final generator = PdfGeneratorService();
    const tools = PdfToolsService();

    test('generates multi-page mixed Studio PDF and extracts text', () async {
      final bytes = await generator.generateStudioDocument(
        title: 'Studio Spec',
        config: const PdfPageConfig(
          paperSize: PdfPaperSize.letter,
          orientation: PdfOrientationMode.portrait,
          fontChoice: PdfFontChoice.helvetica,
          headerText: 'ACME HEADER',
          footerText: 'ACME FOOTER',
          watermarkText: 'DRAFT',
          showPageBorder: true,
        ),
        blocks: const [
          HeadingBlock(id: '1', text: 'Quarterly Engineering Report'),
          ParagraphBlock(
            id: '2',
            text: 'All milestones completed ahead of schedule.',
          ),
          BulletListBlock(
            id: '3',
            items: ['Material 3 UI', 'PDF Power Tools'],
            ordered: true,
          ),
          TableBlock(
            id: '4',
            headers: ['Module', 'Status'],
            rows: [
              ['Studio', 'Ready'],
              ['Tools', 'Verified'],
            ],
          ),
          CalloutBlock(
            id: '5',
            title: 'Key Takeaway',
            text: 'Zero regressions detected.',
          ),
          QrBarcodeBlock(
            id: '6',
            data: 'https://github.com/sivaprasadnk/pdf_creator',
            label: 'Repo Link',
          ),
          PageBreakBlock(id: '7'),
          HeadingBlock(
            id: '8',
            text: 'Appendix Page Two',
            level: HeadingLevel.h2,
          ),
        ],
      );

      expect(bytes, isNotEmpty);
      final info = tools.inspectPdf(bytes);
      expect(info.isValid, isTrue);
      expect(info.pageCount, 2);

      final extracted = tools.extractTextByPage(bytes);
      expect(extracted.length, 2);
      expect(extracted[0], contains('Quarterly Engineering Report'));
      expect(extracted[1], contains('Appendix Page Two'));
    });

    test(
      'merges, reorders/deletes pages, watermarks, and encrypts/unlocks PDFs',
      () async {
        final pdfA = await generator.generateStudioDocument(
          title: 'Doc A',
          config: const PdfPageConfig(fontChoice: PdfFontChoice.helvetica),
          blocks: const [
            HeadingBlock(id: 'a1', text: 'First Document Page 1'),
            PageBreakBlock(id: 'a2'),
            HeadingBlock(id: 'a3', text: 'First Document Page 2'),
          ],
        );

        final pdfB = await generator.generateQrSheetPdf(
          title: 'QR Poster',
          subtitle: 'Scan code',
          payload: 'https://example.com',
          symbology: BarcodeSymbology.qrCode,
          config: const PdfPageConfig(fontChoice: PdfFontChoice.helvetica),
          copiesPerPage: 4,
        );

        final merged = await tools.mergePdfs([pdfA, pdfB]);
        final mergedInfo = tools.inspectPdf(merged);
        expect(mergedInfo.pageCount, 3);

        // Keep page 3 and rotated page 1 (delete page 2)
        final organized = await tools.organizePages(merged, const [
          PageEditInstruction(sourcePageIndex: 2),
          PageEditInstruction(sourcePageIndex: 0, quarterTurns: 1),
        ]);
        final orgInfo = tools.inspectPdf(organized);
        expect(orgInfo.pageCount, 2);
        // Page index 1 was rotated 90 degrees so width > height
        expect(
          orgInfo.pageSizes[1].width,
          greaterThan(orgInfo.pageSizes[1].height),
        );

        // Apply watermark
        final watermarked = await tools.applyWatermark(
          organized,
          text: 'CONFIDENTIAL',
          opacity: 0.25,
        );
        expect(tools.inspectPdf(watermarked).pageCount, 2);

        // Encrypt with AES-256 and then unlock
        final encrypted = await tools.protectPdf(
          watermarked,
          userPassword: 'secret123',
          allowPrint: true,
          allowCopy: false,
        );
        final lockedInfo = tools.inspectPdf(encrypted);
        expect(lockedInfo.requiresPassword, isTrue);

        final withPassInfo = tools.inspectPdf(encrypted, password: 'secret123');
        expect(withPassInfo.isValid, isTrue);
        expect(withPassInfo.pageCount, 2);

        final unlocked = await tools.unlockPdf(
          encrypted,
          password: 'secret123',
        );
        expect(tools.inspectPdf(unlocked).isValid, isTrue);
      },
    );

    test('templates convert cleanly into renderable Studio blocks', () async {
      const invoice = InvoiceTemplateData();
      final bytes = await generator.generateStudioDocument(
        title: 'Invoice Test',
        blocks: invoice.toStudioBlocks(),
        config: invoice.defaultConfig.copyWith(
          fontChoice: PdfFontChoice.helvetica,
        ),
      );
      expect(tools.inspectPdf(bytes).isValid, isTrue);
    });
  });

  group('PdfStorageService & DocumentRepository', () {
    late Directory tempDir;
    late DocumentRepository repo;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('pdf_studio_test_');
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      repo = DocumentRepository(
        storageService: PdfStorageService(overrideDirectory: tempDir),
        preferences: prefs,
      );
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'saves collision-free files, toggles favorites, renames, duplicates, and deletes',
      () async {
        final generator = PdfGeneratorService();
        final sampleBytes = await generator.generateStudioDocument(
          title: 'Sample',
          config: const PdfPageConfig(fontChoice: PdfFontChoice.helvetica),
          blocks: const [ParagraphBlock(id: '1', text: 'Hello PDF')],
        );

        final first = await repo.saveDocument(
          bytes: sampleBytes,
          suggestedName: 'My Report: Q4*2026',
        );
        expect(first.name, 'My Report_ Q4_2026.pdf');

        final second = await repo.saveDocument(
          bytes: sampleBytes,
          suggestedName: 'My Report: Q4*2026',
        );
        expect(second.name, 'My Report_ Q4_2026_1.pdf');

        final favNow = await repo.toggleFavorite(first.path);
        expect(favNow, isTrue);

        final renamed = await repo.renameDocument(
          document: first,
          newName: 'Executive_Summary',
        );
        expect(renamed.name, 'Executive_Summary.pdf');
        expect(renamed.isFavorite, isTrue);

        final copy = await repo.duplicateDocument(renamed);
        expect(copy.name, 'Executive_Summary_copy.pdf');

        final listed = await repo.loadDocuments();
        expect(listed.length, 3);

        await repo.deleteDocuments([copy.path, second.path]);
        final remaining = await repo.loadDocuments();
        expect(remaining.length, 1);
        expect(remaining.first.name, 'Executive_Summary.pdf');
      },
    );
  });
}
