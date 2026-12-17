import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:flutter/material.dart';
import 'package:pdf_creator/data/services/pdf_generator_service.dart';
import 'package:pdf_creator/domain/models/document_block.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';
import 'package:pdf_creator/ui/core/widgets/page_controls_sheet.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';
import 'package:pdf_creator/ui/view_models/app_settings_view_model.dart';
import 'package:provider/provider.dart';

class QrCreatorScreen extends StatefulWidget {
  const QrCreatorScreen({super.key});

  @override
  State<QrCreatorScreen> createState() => _QrCreatorScreenState();
}

class _QrCreatorScreenState extends State<QrCreatorScreen> {
  final PdfGeneratorService _generator = PdfGeneratorService();
  final TextEditingController _titleCtrl = TextEditingController(
    text: 'Scan QR Code',
  );
  final TextEditingController _subtitleCtrl = TextEditingController(
    text: 'Point your camera at the code below',
  );
  final TextEditingController _payloadCtrl = TextEditingController(
    text: 'https://github.com/sivaprasadnk/pdf_creator',
  );

  late PdfPageConfig _config;
  BarcodeSymbology _symbology = BarcodeSymbology.qrCode;
  int _copiesPerPage = 1;
  bool _showRawData = true;

  @override
  void initState() {
    super.initState();
    _config = context.read<AppSettingsViewModel>().defaultPageConfig;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _payloadCtrl.dispose();
    super.dispose();
  }

  bw.Barcode _resolveUiBarcode() {
    return switch (_symbology) {
      BarcodeSymbology.qrCode => bw.Barcode.qrCode(),
      BarcodeSymbology.code128 => bw.Barcode.code128(),
      BarcodeSymbology.ean13 => bw.Barcode.ean13(),
      BarcodeSymbology.pdf417 => bw.Barcode.pdf417(),
    };
  }

  void _applyPreset(String title, String subtitle, String payload) {
    setState(() {
      _symbology = BarcodeSymbology.qrCode;
      _titleCtrl.text = title;
      _subtitleCtrl.text = subtitle;
      _payloadCtrl.text = payload;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final settingsVm = context.watch<AppSettingsViewModel>();
    final isXmas = settingsVm.xmasSnowEnabled;
    final payload =
        _payloadCtrl.text.trim().isEmpty
            ? 'https://example.com'
            : _payloadCtrl.text.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('QR & Barcode PDF'),
        actions: [
          IconButton(
            tooltip:
                isXmas ? 'Disable Xmas Snow Theme' : 'Enable Xmas Snow Theme',
            onPressed: settingsVm.toggleXmasSnow,
            icon: Icon(
              Icons.ac_unit_rounded,
              color: isXmas ? scheme.primary : null,
            ),
          ),
          IconButton(
            tooltip: 'Page & Export Controls',
            onPressed: () async {
              final next = await showPageControlsSheet(
                context,
                initialConfig: _config,
              );
              if (next != null) setState(() => _config = next);
            },
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            tooltip: 'Preview PDF',
            onPressed: () {
              showLivePdfPreviewModal(
                context,
                title: _titleCtrl.text,
                buildPreviewBytes:
                    () => _generator.generateQrSheetPdf(
                      title: _titleCtrl.text,
                      subtitle: _subtitleCtrl.text,
                      payload: payload,
                      symbology: _symbology,
                      config: _config,
                      copiesPerPage: _copiesPerPage,
                      showRawData: _showRawData,
                      applyExportPassword: false,
                    ),
              );
            },
            icon: const Icon(Icons.visibility_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          PageConfigSummaryBar(
            config: _config,
            onTapConfigure: () async {
              final next = await showPageControlsSheet(
                context,
                initialConfig: _config,
              );
              if (next != null) setState(() => _config = next);
            },
          ),
          const SizedBox(height: 14),
          Card(
            clipBehavior: Clip.antiAlias,
            shape:
                isXmas
                    ? RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: scheme.primary.withValues(alpha: 0.45),
                        width: 1.4,
                      ),
                    )
                    : null,
            child: Container(
              decoration:
                  isXmas
                      ? BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            scheme.primary.withValues(alpha: 0.08),
                            scheme.secondary.withValues(alpha: 0.08),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      )
                      : null,
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  if (isXmas) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.ac_unit_rounded,
                            size: 14,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Xmas Snow Edition',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: bw.BarcodeWidget(
                      barcode: _resolveUiBarcode(),
                      data: payload,
                      width: _symbology == BarcodeSymbology.qrCode ? 150 : 230,
                      height: _symbology == BarcodeSymbology.qrCode ? 150 : 80,
                      drawText: _symbology != BarcodeSymbology.qrCode,
                      errorBuilder:
                          (ctx, err) => Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              'Invalid format for ${_symbology.label}',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: scheme.error),
                            ),
                          ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _copiesPerPage == 1
                        ? 'Full-Page Printable Poster Card'
                        : '$_copiesPerPage Printable Sticker Labels per Page',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.language_rounded, size: 16),
                label: const Text('Website'),
                onPressed:
                    () => _applyPreset(
                      'Visit Our Website',
                      'Scan with your phone camera',
                      'https://example.com',
                    ),
              ),
              ActionChip(
                avatar: const Icon(Icons.wifi_rounded, size: 16),
                label: const Text('Wi-Fi Sign'),
                onPressed:
                    () => _applyPreset(
                      'Guest Wi-Fi Access',
                      'Scan to connect automatically',
                      'WIFI:S:OfficeGuest;T:WPA;P:Welcome2026;;',
                    ),
              ),
              ActionChip(
                avatar: const Icon(Icons.contact_mail_outlined, size: 16),
                label: const Text('Contact vCard'),
                onPressed:
                    () => _applyPreset(
                      'Save Contact Card',
                      'Scan to add to Contacts',
                      'BEGIN:VCARD\nVERSION:3.0\nFN:Alex Morgan\nTEL:+15550199\nEMAIL:alex@example.com\nEND:VCARD',
                    ),
              ),
              if (isXmas)
                ActionChip(
                  avatar: Icon(
                    Icons.ac_unit_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                  label: const Text('Holiday Greeting'),
                  onPressed:
                      () => _applyPreset(
                        'Season\'s Greetings!',
                        'Scan for a festive holiday surprise',
                        'Wishing you a Merry Christmas & Happy New Year!',
                      ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<BarcodeSymbology>(
            initialValue: _symbology,
            decoration: const InputDecoration(
              labelText: 'Code Standard',
              prefixIcon: Icon(Icons.qr_code_scanner_rounded),
            ),
            items: [
              for (final s in BarcodeSymbology.values)
                DropdownMenuItem(value: s, child: Text(s.label)),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                _symbology = v;
                if (v == BarcodeSymbology.ean13 &&
                    !RegExp(r'^\d{12,13}$').hasMatch(_payloadCtrl.text)) {
                  _payloadCtrl.text = '590123412345';
                }
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _payloadCtrl,
            minLines: 1,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Payload (URL, Wi-Fi string, SKU, or Text)',
              prefixIcon: Icon(Icons.link_rounded),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Card / Label Title',
              prefixIcon: Icon(Icons.title_rounded),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _subtitleCtrl,
            decoration: const InputDecoration(
              labelText: 'Subtitle / Instructions',
              prefixIcon: Icon(Icons.short_text_rounded),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sheet Layout (Copies per Page)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('Poster (1)')),
              ButtonSegment(value: 4, label: Text('2×2 (4)')),
              ButtonSegment(value: 6, label: Text('2×3 (6)')),
              ButtonSegment(value: 12, label: Text('3×4 (12)')),
            ],
            selected: {_copiesPerPage},
            onSelectionChanged: (s) => setState(() => _copiesPerPage = s.first),
          ),
          const SizedBox(height: 8),
          if (_copiesPerPage == 1 && _symbology == BarcodeSymbology.qrCode)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Print Raw Payload Below QR'),
              value: _showRawData,
              onChanged: (v) => setState(() => _showRawData = v),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: () {
              promptAndSavePdf(
                context,
                suggestedName:
                    _titleCtrl.text.trim().isEmpty
                        ? 'QR_Sheet'
                        : _titleCtrl.text.trim(),
                buildBytes:
                    () => _generator.generateQrSheetPdf(
                      title: _titleCtrl.text,
                      subtitle: _subtitleCtrl.text,
                      payload: payload,
                      symbology: _symbology,
                      config: _config,
                      copiesPerPage: _copiesPerPage,
                      showRawData: _showRawData,
                    ),
              );
            },
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('Save QR / Barcode PDF'),
          ),
        ),
      ),
    );
  }
}
