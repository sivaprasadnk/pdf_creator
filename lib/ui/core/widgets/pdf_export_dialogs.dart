import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:pdf_creator/domain/models/saved_pdf_document.dart';
import 'package:pdf_creator/ui/features/library/pdf_viewer_screen.dart';
import 'package:pdf_creator/ui/view_models/library_view_model.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class PickedPdfSource {
  const PickedPdfSource({required this.name, required this.bytes, this.path});

  final String name;
  final Uint8List bytes;
  final String? path;
}

Future<void> showLivePdfPreviewModal(
  BuildContext context, {
  required String title,
  required Future<Uint8List> Function() buildPreviewBytes,
}) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder:
          (ctx) => Scaffold(
            appBar: AppBar(title: Text('Preview • $title')),
            body: PdfPreview(
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              pdfFileName: '${title.trim().isEmpty ? 'Document' : title}.pdf',
              build: (_) => buildPreviewBytes(),
            ),
          ),
    ),
  );
}

Future<SavedPdfDocument?> promptAndSavePdf(
  BuildContext context, {
  required String suggestedName,
  required Future<Uint8List> Function() buildBytes,
}) async {
  final controller = TextEditingController(
    text:
        p.extension(suggestedName).toLowerCase() == '.pdf'
            ? p.withoutExtension(suggestedName)
            : suggestedName,
  );

  final chosenName = await showDialog<String>(
    context: context,
    builder:
        (ctx) => AlertDialog(
          title: const Text('Save PDF Document'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'File Name',
              suffixText: '.pdf',
              prefixIcon: Icon(Icons.picture_as_pdf_outlined),
            ),
            onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
              icon: const Icon(Icons.save_alt_rounded),
              label: const Text('Save PDF'),
            ),
          ],
        ),
  );

  if (chosenName == null || !context.mounted) return null;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder:
        (_) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text('Generating PDF...'),
                ],
              ),
            ),
          ),
        ),
  );

  try {
    final bytes = await buildBytes();
    if (!context.mounted) return null;
    final libraryVm = context.read<LibraryViewModel>();
    final saved = await libraryVm.savePdf(
      bytes: bytes,
      suggestedName: chosenName.isEmpty ? 'Document' : chosenName,
    );
    if (!context.mounted) return saved;
    Navigator.of(context, rootNavigator: true).pop();
    await _showSavedSuccessSheet(context, saved);
    return saved;
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not create PDF: $e')));
    }
    return null;
  }
}

Future<void> _showSavedSuccessSheet(
  BuildContext context,
  SavedPdfDocument saved,
) async {
  final scheme = Theme.of(context).colorScheme;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder:
        (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    Icons.check_rounded,
                    size: 28,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  saved.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Arvo',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Saved to Library • ${saved.formattedSize}',
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          await SharePlus.instance.share(
                            ShareParams(files: [XFile(saved.path)]),
                          );
                        },
                        icon: const Icon(Icons.share_outlined),
                        label: const Text('Share'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          OpenFilex.open(saved.path);
                        },
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('External'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PdfViewerScreen(document: saved),
                        ),
                      );
                    },
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Open in PDF Viewer'),
                  ),
                ),
              ],
            ),
          ),
        ),
  );
}

Future<PickedPdfSource?> pickSinglePdfSource(BuildContext context) async {
  final list = await pickMultiplePdfSources(context, allowMultiple: false);
  if (list.isEmpty) return null;
  return list.first;
}

Future<List<PickedPdfSource>> pickMultiplePdfSources(
  BuildContext context, {
  bool allowMultiple = true,
}) async {
  final libraryVm = context.read<LibraryViewModel>();
  final savedDocs = libraryVm.allDocuments;

  var sourceChoice = 'device';
  if (savedDocs.isNotEmpty) {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder:
          (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.folder_open_rounded),
                  title: const Text('Browse Device Files'),
                  subtitle: const Text('Select PDF files from storage'),
                  onTap: () => Navigator.of(ctx).pop('device'),
                ),
                ListTile(
                  leading: const Icon(Icons.library_books_outlined),
                  title: const Text('Choose from Saved Library'),
                  subtitle: Text('${savedDocs.length} saved PDFs available'),
                  onTap: () => Navigator.of(ctx).pop('library'),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
    );
    if (chosen == null || !context.mounted) return const [];
    sourceChoice = chosen;
  }

  if (sourceChoice == 'library') {
    if (!context.mounted) return const [];
    return _pickFromSavedLibrarySheet(
      context,
      savedDocs,
      allowMultiple: allowMultiple,
    );
  }

  if (allowMultiple) {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    final results = <PickedPdfSource>[];
    for (final pf in files) {
      final bytes = await _readPlatformFileBytes(pf);
      if (bytes != null) {
        results.add(
          PickedPdfSource(name: pf.name, bytes: bytes, path: pf.path),
        );
      }
    }
    return results;
  } else {
    final pf = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (pf == null) return const [];
    final bytes = await _readPlatformFileBytes(pf);
    if (bytes == null) return const [];
    return [PickedPdfSource(name: pf.name, bytes: bytes, path: pf.path)];
  }
}

Future<Uint8List?> _readPlatformFileBytes(PlatformFile pf) async {
  try {
    return await pf.readAsBytes();
  } catch (_) {
    if (pf.path != null) {
      final f = File(pf.path!);
      if (f.existsSync()) {
        return f.readAsBytes();
      }
    }
    return null;
  }
}

Future<List<PickedPdfSource>> _pickFromSavedLibrarySheet(
  BuildContext context,
  List<SavedPdfDocument> docs, {
  required bool allowMultiple,
}) async {
  final selected = <SavedPdfDocument>{};
  final confirmed = await showModalBottomSheet<List<SavedPdfDocument>>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.65,
            maxChildSize: 0.9,
            builder: (ctx, scrollCtrl) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            allowMultiple
                                ? 'Select PDFs (${selected.length})'
                                : 'Select a PDF',
                            style: const TextStyle(
                              fontFamily: 'Arvo',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (allowMultiple)
                          FilledButton(
                            onPressed:
                                selected.isEmpty
                                    ? null
                                    : () => Navigator.of(
                                      ctx,
                                    ).pop(selected.toList()),
                            child: const Text('Use Selected'),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      itemCount: docs.length,
                      itemBuilder: (ctx, index) {
                        final doc = docs[index];
                        final isChecked = selected.contains(doc);
                        return ListTile(
                          leading: const Icon(
                            Icons.picture_as_pdf_rounded,
                            color: Color(0xFFDC2626),
                          ),
                          title: Text(doc.name),
                          subtitle: Text(doc.formattedSize),
                          trailing:
                              allowMultiple
                                  ? Checkbox(
                                    value: isChecked,
                                    onChanged: (_) {
                                      setSheetState(() {
                                        if (!selected.add(doc)) {
                                          selected.remove(doc);
                                        }
                                      });
                                    },
                                  )
                                  : const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            if (!allowMultiple) {
                              Navigator.of(ctx).pop([doc]);
                            } else {
                              setSheetState(() {
                                if (!selected.add(doc)) {
                                  selected.remove(doc);
                                }
                              });
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );

  if (confirmed == null) return const [];
  final results = <PickedPdfSource>[];
  for (final doc in confirmed) {
    final f = File(doc.path);
    if (f.existsSync()) {
      results.add(
        PickedPdfSource(
          name: doc.name,
          bytes: await f.readAsBytes(),
          path: doc.path,
        ),
      );
    }
  }
  return results;
}
