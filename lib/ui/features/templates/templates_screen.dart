import 'package:flutter/material.dart';
import 'package:pdf_creator/domain/models/pdf_template_models.dart';
import 'package:pdf_creator/ui/features/templates/template_editor_screen.dart';

class TemplatesScreen extends StatelessWidget {
  const TemplatesScreen({super.key});

  IconData _iconFor(PdfTemplateKind kind) {
    return switch (kind) {
      PdfTemplateKind.invoice => Icons.receipt_long_rounded,
      PdfTemplateKind.receipt => Icons.verified_outlined,
      PdfTemplateKind.resume => Icons.badge_outlined,
      PdfTemplateKind.meetingNotes => Icons.assignment_outlined,
    };
  }

  List<String> _highlightsFor(PdfTemplateKind kind) {
    return switch (kind) {
      PdfTemplateKind.invoice => const [
        'Auto Line Totals',
        'Tax & Discount',
        'Payment QR',
      ],
      PdfTemplateKind.receipt => const [
        'Paid Badge',
        'Transaction Metadata',
        'Verification QR',
      ],
      PdfTemplateKind.resume => const [
        'ATS Clean Layout',
        'Skills & Experience',
        'Portfolio QR',
      ],
      PdfTemplateKind.meetingNotes => const [
        'Executive Summary',
        'Checklist Decisions',
        'Action Table',
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Text(
          'Ready-to-Use Templates',
          style: TextStyle(
            fontFamily: 'Arvo',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Fill structured fields for instant export, or send any template into Document Studio to add images, tables, and custom blocks.',
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
        ),
        const SizedBox(height: 16),
        for (final kind in PdfTemplateKind.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TemplateEditorScreen(kind: kind),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Color(
                                kind.accentHex,
                              ).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              _iconFor(kind),
                              color: Color(kind.accentHex),
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  kind.title,
                                  style: const TextStyle(
                                    fontFamily: 'Arvo',
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  kind.subtitle,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final tag in _highlightsFor(kind))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest
                                    .withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                tag,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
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
