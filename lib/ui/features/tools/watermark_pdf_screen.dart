import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:pdf_creator/data/services/pdf_tools_service.dart';
import 'package:pdf_creator/ui/core/app_theme.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';

class WatermarkPdfScreen extends StatefulWidget {
  const WatermarkPdfScreen({super.key, this.initialSource});

  final PickedPdfSource? initialSource;

  @override
  State<WatermarkPdfScreen> createState() => _WatermarkPdfScreenState();
}

class _WatermarkPdfScreenState extends State<WatermarkPdfScreen> {
  final PdfToolsService _tools = const PdfToolsService();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _textCtrl = TextEditingController(
    text: 'CONFIDENTIAL',
  );

  PickedPdfSource? _source;
  Uint8List? _watermarkImage;
  double _opacity = 0.18;
  double _fontSize = 44.0;
  bool _diagonal = true;
  int _colorValue = 0xFFDC2626;

  @override
  void initState() {
    super.initState();
    _source = widget.initialSource;
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    final picked = await pickSinglePdfSource(context);
    if (picked == null || !mounted) return;
    final info = _tools.inspectPdf(picked.bytes);
    if (info.requiresPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unlock password-protected PDF before watermarking.'),
        ),
      );
      return;
    }
    setState(() => _source = picked);
  }

  Future<void> _pickLogo() async {
    final img = await _picker.pickImage(source: ImageSource.gallery);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    if (mounted) setState(() => _watermarkImage = bytes);
  }

  Future<Uint8List> _buildWatermarked() {
    return _tools.applyWatermark(
      _source!.bytes,
      text: _textCtrl.text,
      imageBytes: _watermarkImage,
      opacity: _opacity,
      diagonal: _diagonal,
      fontSize: _fontSize,
      colorValue: _colorValue,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const presets = ['CONFIDENTIAL', 'DRAFT', 'PAID', 'APPROVED', 'SAMPLE'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watermark PDF'),
        actions: [
          if (_source != null)
            IconButton(
              tooltip: 'Preview Watermarked PDF',
              onPressed: () {
                showLivePdfPreviewModal(
                  context,
                  title: 'Watermarked PDF',
                  buildPreviewBytes: _buildWatermarked,
                );
              },
              icon: const Icon(Icons.visibility_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.picture_as_pdf_rounded,
                color: Color(0xFFDC2626),
              ),
              title: Text(
                _source?.name ?? 'No PDF selected',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                _source == null
                    ? 'Select a PDF from Library or device'
                    : 'Ready to stamp across all pages',
              ),
              trailing: FilledButton.tonal(
                onPressed: _pickPdf,
                child: Text(_source == null ? 'Select PDF' : 'Change'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textCtrl,
            decoration: const InputDecoration(
              labelText: 'Watermark Stamp Text',
              prefixIcon: Icon(Icons.branding_watermark_outlined),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final word in presets)
                ActionChip(
                  label: Text(word),
                  onPressed: () => setState(() => _textCtrl.text = word),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Diagonal 45° Orientation'),
            subtitle: const Text('Turn off to center horizontally'),
            value: _diagonal,
            onChanged: (v) => setState(() => _diagonal = v),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Stamp Font Size'),
              const Spacer(),
              Text('${_fontSize.round()} pt'),
            ],
          ),
          Slider(
            value: _fontSize,
            min: 20,
            max: 84,
            divisions: 16,
            onChanged: (v) => setState(() => _fontSize = v),
          ),
          Row(
            children: [
              const Text('Opacity'),
              const Spacer(),
              Text('${(_opacity * 100).round()}%'),
            ],
          ),
          Slider(
            value: _opacity,
            min: 0.06,
            max: 0.60,
            divisions: 9,
            onChanged: (v) => setState(() => _opacity = v),
          ),
          const SizedBox(height: 8),
          const Text(
            'Stamp Color',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            children: [
              for (final hex in AppConstants.pdfAccentSwatches)
                GestureDetector(
                  onTap: () => setState(() => _colorValue = hex),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            _colorValue == hex
                                ? scheme.onSurface
                                : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child:
                        _colorValue == hex
                            ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                            : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _pickLogo,
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  _watermarkImage == null
                      ? 'Optional Logo Image'
                      : 'Change Logo Image',
                ),
              ),
              if (_watermarkImage != null) ...[
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: () => setState(() => _watermarkImage = null),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed:
                _source == null
                    ? null
                    : () {
                      final stem = p.basenameWithoutExtension(_source!.name);
                      promptAndSavePdf(
                        context,
                        suggestedName: '${stem}_watermarked',
                        buildBytes: _buildWatermarked,
                      );
                    },
            icon: const Icon(Icons.branding_watermark_rounded),
            label: const Text('Apply Watermark & Save'),
          ),
        ),
      ),
    );
  }
}
