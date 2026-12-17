import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:pdf_creator/data/services/pdf_tools_service.dart';
import 'package:pdf_creator/domain/models/saved_pdf_document.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';
import 'package:pdf_creator/ui/features/tools/extract_text_screen.dart';
import 'package:pdf_creator/ui/features/tools/organize_pages_screen.dart';
import 'package:pdf_creator/ui/features/tools/protect_pdf_screen.dart';
import 'package:pdf_creator/ui/features/tools/watermark_pdf_screen.dart';
import 'package:pdf_creator/ui/view_models/library_view_model.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class PdfViewerScreen extends StatefulWidget {
  const PdfViewerScreen({super.key, required this.document});

  final SavedPdfDocument document;

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final PdfToolsService _tools = const PdfToolsService();
  late SavedPdfDocument _doc;
  Uint8List? _bytes;
  PdfInspectionResult? _inspection;

  @override
  void initState() {
    super.initState();
    _doc = widget.document;
    _loadBytes();
  }

  Future<void> _loadBytes() async {
    final file = File(_doc.path);
    if (!file.existsSync()) return;
    final bytes = await file.readAsBytes();
    final info = _tools.inspectPdf(bytes);
    if (mounted) {
      setState(() {
        _bytes = bytes;
        _inspection = info;
      });
    }
  }

  Future<void> _promptRename() async {
    final ctrl = TextEditingController(
      text: p.basenameWithoutExtension(_doc.name),
    );
    final newName = await showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Rename PDF'),
            content: TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'New Name',
                suffixText: '.pdf',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
                child: const Text('Rename'),
              ),
            ],
          ),
    );
    if (newName == null || newName.isEmpty || !mounted) return;
    final renamed = await context.read<LibraryViewModel>().renameDocument(
      _doc,
      newName,
    );
    if (mounted) {
      setState(() => _doc = renamed);
    }
  }

  PickedPdfSource? get _asPickedSource {
    if (_bytes == null) return null;
    return PickedPdfSource(name: _doc.name, bytes: _bytes!, path: _doc.path);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLocked = _inspection?.requiresPassword ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _doc.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16),
            ),
            if (_inspection != null && !isLocked)
              Text(
                '${_inspection!.pageCount} pages • ${_doc.formattedSize}',
                style: TextStyle(
                  fontFamily: 'OpenSans',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Share PDF',
            onPressed: () {
              SharePlus.instance.share(ShareParams(files: [XFile(_doc.path)]));
            },
            icon: const Icon(Icons.share_outlined),
          ),
          PopupMenuButton<String>(
            onSelected: (action) {
              final src = _asPickedSource;
              switch (action) {
                case 'rename':
                  _promptRename();
                case 'external':
                  OpenFilex.open(_doc.path);
                case 'organize':
                  if (src != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OrganizePagesScreen(initialSource: src),
                      ),
                    );
                  }
                case 'watermark':
                  if (src != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => WatermarkPdfScreen(initialSource: src),
                      ),
                    );
                  }
                case 'protect':
                  if (src != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProtectPdfScreen(initialSource: src),
                      ),
                    );
                  }
                case 'extract':
                  if (src != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ExtractTextScreen(initialSource: src),
                      ),
                    );
                  }
              }
            },
            itemBuilder:
                (_) => const [
                  PopupMenuItem(
                    value: 'rename',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.drive_file_rename_outline),
                      title: Text('Rename'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'external',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.open_in_new_rounded),
                      title: Text('Open in External App'),
                    ),
                  ),
                  PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'organize',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.grid_view_rounded),
                      title: Text('Organize / Split Pages'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'watermark',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.branding_watermark_outlined),
                      title: Text('Stamp Watermark'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'protect',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.enhanced_encryption_outlined),
                      title: Text('Password Protect / Unlock'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'extract',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.text_snippet_outlined),
                      title: Text('Extract Text to Studio'),
                    ),
                  ),
                ],
          ),
        ],
      ),
      body:
          _bytes == null
              ? const Center(child: CircularProgressIndicator())
              : isLocked
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: scheme.primaryContainer,
                        child: Icon(
                          Icons.lock_rounded,
                          size: 32,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Password-Protected PDF',
                        style: TextStyle(
                          fontFamily: 'Arvo',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'This file is encrypted with AES-256. Unlock a copy with your password or open it in an external PDF reader.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: () {
                              final src = _asPickedSource;
                              if (src == null) return;
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder:
                                      (_) =>
                                          ProtectPdfScreen(initialSource: src),
                                ),
                              );
                            },
                            icon: const Icon(Icons.lock_open_rounded),
                            label: const Text('Unlock Copy'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => OpenFilex.open(_doc.path),
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: const Text('Open Externally'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
              : PdfPreview(
                canChangePageFormat: false,
                canChangeOrientation: false,
                canDebug: false,
                pdfFileName: _doc.name,
                build: (_) async => _bytes!,
              ),
    );
  }
}
