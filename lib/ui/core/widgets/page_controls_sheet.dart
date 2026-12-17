import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';
import 'package:pdf_creator/ui/core/app_theme.dart';

class PageConfigSummaryBar extends StatelessWidget {
  const PageConfigSummaryBar({
    super.key,
    required this.config,
    required this.onTapConfigure,
  });

  final PdfPageConfig config;
  final VoidCallback onTapConfigure;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTapConfigure,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: Color(config.accentColorValue),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    config.summaryLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  _Badge(label: config.fontChoice.label),
                  _Badge(label: config.imageCompression.label),
                  if (config.hasWatermark) const _Badge(label: 'Watermark'),
                  if (config.hasPassword) const _Badge(label: 'Encrypted'),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.tune_rounded, size: 19, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

Future<PdfPageConfig?> showPageControlsSheet(
  BuildContext context, {
  required PdfPageConfig initialConfig,
}) {
  return showModalBottomSheet<PdfPageConfig>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _PageControlsSheetBody(initialConfig: initialConfig),
  );
}

class _PageControlsSheetBody extends StatefulWidget {
  const _PageControlsSheetBody({required this.initialConfig});

  final PdfPageConfig initialConfig;

  @override
  State<_PageControlsSheetBody> createState() => _PageControlsSheetBodyState();
}

class _PageControlsSheetBodyState extends State<_PageControlsSheetBody> {
  late PdfPageConfig _config;
  late final TextEditingController _headerCtrl;
  late final TextEditingController _footerCtrl;
  late final TextEditingController _watermarkCtrl;
  late final TextEditingController _passwordCtrl;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig;
    _headerCtrl = TextEditingController(text: _config.headerText);
    _footerCtrl = TextEditingController(text: _config.footerText);
    _watermarkCtrl = TextEditingController(text: _config.watermarkText);
    _passwordCtrl = TextEditingController(text: _config.exportPassword);
  }

  @override
  void dispose() {
    _headerCtrl.dispose();
    _footerCtrl.dispose();
    _watermarkCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickWatermarkImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _config = _config.copyWith(watermarkImageBytes: bytes);
    });
  }

  void _apply() {
    final updated = _config.copyWith(
      headerText: _headerCtrl.text,
      footerText: _footerCtrl.text,
      watermarkText: _watermarkCtrl.text,
      exportPassword: _passwordCtrl.text,
    );
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
                child: Row(
                  children: [
                    Icon(Icons.tune_rounded, color: scheme.primary),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Page & Export Controls',
                        style: TextStyle(
                          fontFamily: 'Arvo',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _config = const PdfPageConfig();
                          _headerCtrl.clear();
                          _footerCtrl.clear();
                          _watermarkCtrl.clear();
                          _passwordCtrl.clear();
                        });
                      },
                      child: const Text('Reset'),
                    ),
                    const SizedBox(width: 4),
                    FilledButton(onPressed: _apply, child: const Text('Apply')),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  children: [
                    const _SectionTitle('Paper Size & Orientation'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final size in PdfPaperSize.values)
                          ChoiceChip(
                            label: Text(size.label),
                            selected: _config.paperSize == size,
                            onSelected: (_) {
                              setState(() {
                                _config = _config.copyWith(paperSize: size);
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<PdfOrientationMode>(
                      segments: const [
                        ButtonSegment(
                          value: PdfOrientationMode.portrait,
                          icon: Icon(Icons.crop_portrait_rounded),
                          label: Text('Portrait'),
                        ),
                        ButtonSegment(
                          value: PdfOrientationMode.landscape,
                          icon: Icon(Icons.crop_landscape_rounded),
                          label: Text('Landscape'),
                        ),
                      ],
                      selected: {_config.orientation},
                      onSelectionChanged: (selection) {
                        setState(() {
                          _config = _config.copyWith(
                            orientation: selection.first,
                          );
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    _SectionTitle(
                      'Page Margins (${_config.marginPoints.round()} pt)',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(
                          label: const Text('Compact (16pt)'),
                          onPressed:
                              () => setState(
                                () =>
                                    _config = _config.copyWith(
                                      marginPoints: 16,
                                    ),
                              ),
                        ),
                        ActionChip(
                          label: const Text('Normal (32pt)'),
                          onPressed:
                              () => setState(
                                () =>
                                    _config = _config.copyWith(
                                      marginPoints: 32,
                                    ),
                              ),
                        ),
                        ActionChip(
                          label: const Text('Wide (54pt)'),
                          onPressed:
                              () => setState(
                                () =>
                                    _config = _config.copyWith(
                                      marginPoints: 54,
                                    ),
                              ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _config.marginPoints,
                      min: 0,
                      max: 72,
                      divisions: 18,
                      label: '${_config.marginPoints.round()} pt',
                      onChanged: (v) {
                        setState(() {
                          _config = _config.copyWith(marginPoints: v);
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    const _SectionTitle('Typography & Accent Color'),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<PdfFontChoice>(
                      initialValue: _config.fontChoice,
                      decoration: const InputDecoration(
                        labelText: 'PDF Font Family',
                        prefixIcon: Icon(Icons.font_download_outlined),
                      ),
                      items: [
                        for (final font in PdfFontChoice.values)
                          DropdownMenuItem(
                            value: font,
                            child: Text('${font.label} — ${font.description}'),
                          ),
                      ],
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          _config = _config.copyWith(fontChoice: val);
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Text(
                          'Base Text Size',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Text('${_config.baseFontSize.toStringAsFixed(1)} pt'),
                      ],
                    ),
                    Slider(
                      value: _config.baseFontSize,
                      min: 9,
                      max: 20,
                      divisions: 22,
                      onChanged: (v) {
                        setState(() {
                          _config = _config.copyWith(baseFontSize: v);
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final hex in AppConstants.pdfAccentSwatches)
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _config = _config.copyWith(
                                  accentColorValue: hex,
                                );
                              });
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Color(hex),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      _config.accentColorValue == hex
                                          ? scheme.onSurface
                                          : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                              child:
                                  _config.accentColorValue == hex
                                      ? const Icon(
                                        Icons.check,
                                        size: 18,
                                        color: Colors.white,
                                      )
                                      : null,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const _SectionTitle('Headers, Footers & Borders'),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show Page Numbers'),
                      subtitle: const Text('Adds "Page X of Y" in the footer'),
                      value: _config.showPageNumbers,
                      onChanged: (v) {
                        setState(() {
                          _config = _config.copyWith(showPageNumbers: v);
                        });
                      },
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Draw Page Border Frame'),
                      subtitle: const Text(
                        'Surrounds each page with an accent border',
                      ),
                      value: _config.showPageBorder,
                      onChanged: (v) {
                        setState(() {
                          _config = _config.copyWith(showPageBorder: v);
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _headerCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Running Header Text (optional)',
                        hintText: 'e.g. Company Name • Confidential Report',
                        prefixIcon: Icon(Icons.vertical_align_top_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _footerCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Running Footer Text (optional)',
                        hintText: 'e.g. Generated with PDF Studio',
                        prefixIcon: Icon(Icons.vertical_align_bottom_rounded),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _SectionTitle('Image Quality & Compression'),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<ImageCompressionPreset>(
                      initialValue: _config.imageCompression,
                      decoration: const InputDecoration(
                        labelText: 'Compression Level',
                        prefixIcon: Icon(Icons.compress_rounded),
                      ),
                      items: [
                        for (final preset in ImageCompressionPreset.values)
                          DropdownMenuItem(
                            value: preset,
                            child: Text(
                              '${preset.label} — ${preset.description}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          _config = _config.copyWith(imageCompression: val);
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    const _SectionTitle('Watermark'),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _watermarkCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Diagonal Watermark Text (optional)',
                        hintText: 'e.g. DRAFT, CONFIDENTIAL, SAMPLE',
                        prefixIcon: Icon(Icons.branding_watermark_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickWatermarkImage,
                          icon: const Icon(Icons.image_outlined),
                          label: Text(
                            _config.watermarkImageBytes == null
                                ? 'Pick Watermark Image'
                                : 'Change Watermark Image',
                          ),
                        ),
                        if (_config.watermarkImageBytes != null) ...[
                          const SizedBox(width: 10),
                          IconButton.filledTonal(
                            tooltip: 'Remove watermark image',
                            onPressed: () {
                              setState(() {
                                _config = _config.copyWith(
                                  clearWatermarkImage: true,
                                );
                              });
                            },
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Text('Watermark Opacity'),
                        const Spacer(),
                        Text('${(_config.watermarkOpacity * 100).round()}%'),
                      ],
                    ),
                    Slider(
                      value: _config.watermarkOpacity,
                      min: 0.05,
                      max: 0.50,
                      divisions: 9,
                      onChanged: (v) {
                        setState(() {
                          _config = _config.copyWith(watermarkOpacity: v);
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    const _SectionTitle('Security (Optional)'),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Encrypt with Open Password (AES-256)',
                        hintText: 'Leave blank for unencrypted PDF',
                        prefixIcon: Icon(Icons.lock_outline_rounded),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: scheme.primary,
      ),
    );
  }
}
