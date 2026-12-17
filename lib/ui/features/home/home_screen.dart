import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_thumbnail_card.dart';
import 'package:pdf_creator/ui/features/library/pdf_viewer_screen.dart';
import 'package:pdf_creator/ui/features/quick_creators/images_to_pdf_screen.dart';
import 'package:pdf_creator/ui/features/quick_creators/qr_creator_screen.dart';
import 'package:pdf_creator/ui/features/studio/document_studio_screen.dart';
import 'package:pdf_creator/ui/features/tools/merge_pdf_screen.dart';
import 'package:pdf_creator/ui/view_models/app_settings_view_model.dart';
import 'package:pdf_creator/ui/view_models/library_view_model.dart';
import 'package:pdf_creator/ui/view_models/studio_view_model.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onNavigateToTab});

  final ValueChanged<int> onNavigateToTab;

  void _openStudioBlank(BuildContext context) {
    final defaultCfg = context.read<AppSettingsViewModel>().defaultPageConfig;
    context.read<StudioViewModel>().resetToStarterDocument(
      baseConfig: defaultCfg,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DocumentStudioScreen()),
    );
  }

  void _openStudioChecklist(BuildContext context) {
    final defaultCfg = context.read<AppSettingsViewModel>().defaultPageConfig;
    context.read<StudioViewModel>().resetToQuickListDocument(
      baseConfig: defaultCfg,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DocumentStudioScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final libraryVm = context.watch<LibraryViewModel>();
    final recents = libraryVm.recentDocuments;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Hero Document Studio Card
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [Color(0xFF4F46E5), Color(0xFF0284C7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => _openStudioBlank(context),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'MIXED DOCUMENT STUDIO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Build Rich Multi-Block PDFs',
                      style: TextStyle(
                        fontFamily: 'Arvo',
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Combine headings, paragraphs, checklists, photos, tables, callouts, watermarks, and QR codes in one document.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF4F46E5),
                      ),
                      onPressed: () => _openStudioBlank(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Open Document Studio'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Quick Creators',
          style: TextStyle(
            fontFamily: 'Arvo',
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.32,
          children: [
            _QuickActionCard(
              icon: Icons.photo_library_outlined,
              title: 'Images to PDF',
              subtitle: 'Multi-photo & 4-grid layouts',
              accent: const Color(0xFF0284C7),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder:
                        (_) => const ImagesToPdfScreen(
                          initialSource: ImageSource.gallery,
                        ),
                  ),
                );
              },
            ),
            _QuickActionCard(
              icon: Icons.document_scanner_outlined,
              title: 'Camera Scan',
              subtitle: 'Snap pages & compress',
              accent: const Color(0xFF059669),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder:
                        (_) => const ImagesToPdfScreen(
                          initialSource: ImageSource.camera,
                        ),
                  ),
                );
              },
            ),
            _QuickActionCard(
              icon: Icons.checklist_rounded,
              title: 'Notes & Lists',
              subtitle: 'Bullets, steps & plain text',
              accent: const Color(0xFF7C3AED),
              onTap: () => _openStudioChecklist(context),
            ),
            _QuickActionCard(
              icon: Icons.qr_code_2_rounded,
              title: 'QR & Barcodes',
              subtitle: 'Posters & printable sticker grids',
              accent: const Color(0xFFD97706),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const QrCreatorScreen(),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Shortcuts bar to Templates & Merge
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onNavigateToTab(1),
                icon: const Icon(Icons.dashboard_customize_outlined, size: 18),
                label: const Text('Invoices & Templates'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MergePdfScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.call_merge_rounded, size: 18),
                label: const Text('Merge PDFs'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Text(
              'Recent Documents',
              style: TextStyle(
                fontFamily: 'Arvo',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            if (libraryVm.allDocuments.isNotEmpty)
              TextButton(
                onPressed: () => onNavigateToTab(3),
                child: Text('View All (${libraryVm.allDocuments.length})'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (recents.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      Icons.picture_as_pdf_outlined,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'PDFs you create or edit will appear here for instant 1-tap viewing and sharing.',
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final doc in recents)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PdfViewerScreen(document: doc),
                    ),
                  );
                },
                leading: SizedBox(
                  width: 42,
                  height: 52,
                  child: PdfFirstPageThumbnail(
                    filePath: doc.path,
                    borderRadius: 8,
                  ),
                ),
                title: Text(
                  doc.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(doc.formattedSize),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Arvo',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
