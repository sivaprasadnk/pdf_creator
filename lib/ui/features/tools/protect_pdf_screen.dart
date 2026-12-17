import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:pdf_creator/data/services/pdf_tools_service.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';

class ProtectPdfScreen extends StatefulWidget {
  const ProtectPdfScreen({super.key, this.initialSource});

  final PickedPdfSource? initialSource;

  @override
  State<ProtectPdfScreen> createState() => _ProtectPdfScreenState();
}

class _ProtectPdfScreenState extends State<ProtectPdfScreen> {
  final PdfToolsService _tools = const PdfToolsService();
  final TextEditingController _userPassCtrl = TextEditingController();
  final TextEditingController _ownerPassCtrl = TextEditingController();

  PickedPdfSource? _source;
  bool _unlockMode = false;
  bool _allowPrint = true;
  bool _allowCopy = true;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialSource != null) {
      _source = widget.initialSource;
      final info = _tools.inspectPdf(widget.initialSource!.bytes);
      if (info.requiresPassword) {
        _unlockMode = true;
      }
    }
  }

  @override
  void dispose() {
    _userPassCtrl.dispose();
    _ownerPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    final picked = await pickSinglePdfSource(context);
    if (picked == null || !mounted) return;
    final info = _tools.inspectPdf(picked.bytes);
    setState(() {
      _source = picked;
      if (info.requiresPassword) {
        _unlockMode = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasPassword = _userPassCtrl.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Password & Security')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.lock_outline_rounded),
                label: Text('Encrypt PDF'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.lock_open_rounded),
                label: Text('Unlock PDF'),
              ),
            ],
            selected: {_unlockMode},
            onSelectionChanged: (s) => setState(() => _unlockMode = s.first),
          ),
          const SizedBox(height: 16),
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
                _unlockMode
                    ? 'Enter existing password below to save an unlocked copy'
                    : 'Protects file with AES-256 encryption',
              ),
              trailing: FilledButton.tonal(
                onPressed: _pickPdf,
                child: Text(_source == null ? 'Select PDF' : 'Change'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _userPassCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText:
                  _unlockMode
                      ? 'Current PDF Password'
                      : 'Open Password (Required to view PDF)',
              prefixIcon: const Icon(Icons.key_rounded),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (!_unlockMode) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _ownerPassCtrl,
              obscureText: _obscure,
              decoration: const InputDecoration(
                labelText: 'Owner / Permissions Password (optional)',
                prefixIcon: Icon(Icons.admin_panel_settings_outlined),
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Allow Printing'),
              subtitle: const Text('Permit recipients to print the PDF'),
              value: _allowPrint,
              onChanged: (v) => setState(() => _allowPrint = v),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Allow Copying Text'),
              subtitle: const Text(
                'Permit recipients to select and copy content',
              ),
              value: _allowCopy,
              onChanged: (v) => setState(() => _allowCopy = v),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed:
                (_source == null || !hasPassword)
                    ? null
                    : () {
                      final stem = p.basenameWithoutExtension(_source!.name);
                      if (_unlockMode) {
                        promptAndSavePdf(
                          context,
                          suggestedName: '${stem}_unlocked',
                          buildBytes:
                              () => _tools.unlockPdf(
                                _source!.bytes,
                                password: _userPassCtrl.text.trim(),
                              ),
                        );
                      } else {
                        promptAndSavePdf(
                          context,
                          suggestedName: '${stem}_protected',
                          buildBytes:
                              () => _tools.protectPdf(
                                _source!.bytes,
                                userPassword: _userPassCtrl.text.trim(),
                                ownerPassword: _ownerPassCtrl.text.trim(),
                                allowPrint: _allowPrint,
                                allowCopy: _allowCopy,
                              ),
                        );
                      }
                    },
            icon: Icon(
              _unlockMode ? Icons.lock_open_rounded : Icons.lock_rounded,
            ),
            label: Text(
              _unlockMode ? 'Unlock & Save PDF' : 'Encrypt & Save PDF',
            ),
          ),
        ),
      ),
    );
  }
}
