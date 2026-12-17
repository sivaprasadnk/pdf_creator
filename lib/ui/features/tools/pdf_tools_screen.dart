import 'package:flutter/material.dart';
import 'package:pdf_creator/ui/features/tools/extract_text_screen.dart';
import 'package:pdf_creator/ui/features/tools/merge_pdf_screen.dart';
import 'package:pdf_creator/ui/features/tools/organize_pages_screen.dart';
import 'package:pdf_creator/ui/features/tools/protect_pdf_screen.dart';
import 'package:pdf_creator/ui/features/tools/watermark_pdf_screen.dart';

class PdfToolsScreen extends StatelessWidget {
  const PdfToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final tools = <
      ({
        IconData icon,
        String title,
        String subtitle,
        Color color,
        WidgetBuilder screenBuilder,
      })
    >[
      (
        icon: Icons.call_merge_rounded,
        title: 'Merge PDFs',
        subtitle:
            'Combine multiple PDF documents in custom order while keeping vector quality',
        color: const Color(0xFF4F46E5),
        screenBuilder: (_) => const MergePdfScreen(),
      ),
      (
        icon: Icons.grid_view_rounded,
        title: 'Organize, Rotate & Split Pages',
        subtitle:
            'Preview page thumbnails, drag to reorder, rotate 90°, or delete unwanted pages',
        color: const Color(0xFF0284C7),
        screenBuilder: (_) => const OrganizePagesScreen(),
      ),
      (
        icon: Icons.branding_watermark_outlined,
        title: 'Stamp Watermark',
        subtitle:
            'Overlay diagonal text (CONFIDENTIAL, DRAFT, PAID) or logo watermark on any PDF',
        color: const Color(0xFFD97706),
        screenBuilder: (_) => const WatermarkPdfScreen(),
      ),
      (
        icon: Icons.enhanced_encryption_outlined,
        title: 'Password Protect & Unlock',
        subtitle:
            'Encrypt PDFs with AES-256 open/permission passwords or unlock encrypted files',
        color: const Color(0xFF059669),
        screenBuilder: (_) => const ProtectPdfScreen(),
      ),
      (
        icon: Icons.text_snippet_outlined,
        title: 'Extract Text to Studio',
        subtitle:
            'Pull selectable text out of any PDF to copy or edit inside Document Studio',
        color: const Color(0xFF7C3AED),
        screenBuilder: (_) => const ExtractTextScreen(),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Text(
          'PDF Power Tools',
          style: TextStyle(
            fontFamily: 'Arvo',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Modify existing PDFs directly on device — pick files from your Saved Library or storage.',
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
        ),
        const SizedBox(height: 16),
        for (final tool in tools)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute<void>(builder: tool.screenBuilder));
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tool.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(tool.icon, color: tool.color, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tool.title,
                              style: const TextStyle(
                                fontFamily: 'Arvo',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tool.subtitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
