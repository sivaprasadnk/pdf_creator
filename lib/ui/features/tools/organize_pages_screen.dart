import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:pdf_creator/data/services/pdf_tools_service.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';
import 'package:printing/printing.dart';

class OrganizePagesScreen extends StatefulWidget {
  const OrganizePagesScreen({super.key, this.initialSource});

  final PickedPdfSource? initialSource;

  @override
  State<OrganizePagesScreen> createState() => _OrganizePagesScreenState();
}

class _OrganizePagesScreenState extends State<OrganizePagesScreen> {
  final PdfToolsService _tools = const PdfToolsService();

  PickedPdfSource? _source;
  List<PageEditInstruction> _pages = [];
  final Map<int, Uint8List> _thumbnails = {};
  bool _isRasterizing = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialSource != null) {
      _loadSource(widget.initialSource!);
    }
  }

  Future<void> _pickPdf() async {
    final picked = await pickSinglePdfSource(context);
    if (picked != null && mounted) {
      await _loadSource(picked);
    }
  }

  Future<void> _loadSource(PickedPdfSource src) async {
    final info = _tools.inspectPdf(src.bytes);
    if (info.requiresPassword) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This PDF is password-protected. Unlock it first in Password Tools.',
            ),
          ),
        );
      }
      return;
    }
    if (!info.isValid) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read pages from this PDF.')),
        );
      }
      return;
    }

    setState(() {
      _source = src;
      _pages = [
        for (var i = 0; i < info.pageCount; i++)
          PageEditInstruction(sourcePageIndex: i),
      ];
      _thumbnails.clear();
      _isRasterizing = true;
    });

    try {
      var pageIdx = 0;
      await for (final raster in Printing.raster(src.bytes, dpi: 68)) {
        final png = await raster.toPng();
        if (!mounted) return;
        setState(() {
          _thumbnails[pageIdx] = png;
        });
        pageIdx++;
      }
    } catch (_) {
      // Fallback placeholder numbers remain visible.
    } finally {
      if (mounted) {
        setState(() => _isRasterizing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Organize Pages'),
        actions: [
          if (_source != null)
            IconButton(
              tooltip: 'Pick another PDF',
              onPressed: _pickPdf,
              icon: const Icon(Icons.folder_open_rounded),
            ),
          if (_source != null && _pages.isNotEmpty)
            IconButton(
              tooltip: 'Preview Edited PDF',
              onPressed: () {
                showLivePdfPreviewModal(
                  context,
                  title: 'Organized PDF',
                  buildPreviewBytes:
                      () => _tools.organizePages(_source!.bytes, _pages),
                );
              },
              icon: const Icon(Icons.visibility_outlined),
            ),
        ],
      ),
      body:
          _source == null
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: scheme.primaryContainer,
                        child: Icon(
                          Icons.grid_view_rounded,
                          size: 34,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Reorder, Rotate, or Remove Pages',
                        style: TextStyle(
                          fontFamily: 'Arvo',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pick a PDF to view every page, rotate upside-down scans, delete extra pages, or drag to reorder.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _pickPdf,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('Select PDF'),
                      ),
                    ],
                  ),
                ),
              )
              : Column(
                children: [
                  if (_isRasterizing)
                    const LinearProgressIndicator(minHeight: 2),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${_source!.name} • ${_pages.length} pages kept',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _loadSource(_source!),
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: _pages.length,
                      onReorder: (oldIndex, newIndex) {
                        setState(() {
                          if (oldIndex < newIndex) newIndex -= 1;
                          final item = _pages.removeAt(oldIndex);
                          _pages.insert(newIndex, item);
                        });
                      },
                      itemBuilder: (context, index) {
                        final item = _pages[index];
                        final thumb = _thumbnails[item.sourcePageIndex];

                        return Card(
                          key: ObjectKey(item),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Container(
                                  width: 60,
                                  height: 78,
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: scheme.outlineVariant,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(7),
                                    child:
                                        thumb != null
                                            ? RotatedBox(
                                              quarterTurns: item.quarterTurns,
                                              child: Image.memory(
                                                thumb,
                                                fit: BoxFit.contain,
                                              ),
                                            )
                                            : Center(
                                              child: Text(
                                                'P${item.sourcePageIndex + 1}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Output Page #${index + 1}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Original Page ${item.sourcePageIndex + 1}'
                                        '${item.quarterTurns == 0 ? '' : ' • Rotated ${item.quarterTurns * 90}°'}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Rotate 90°',
                                  onPressed: () {
                                    setState(() {
                                      _pages[index] = item.copyWith(
                                        quarterTurns:
                                            (item.quarterTurns + 1) % 4,
                                      );
                                    });
                                  },
                                  icon: const Icon(Icons.rotate_right_rounded),
                                ),
                                IconButton(
                                  tooltip: 'Delete page',
                                  onPressed:
                                      _pages.length <= 1
                                          ? null
                                          : () {
                                            setState(
                                              () => _pages.removeAt(index),
                                            );
                                          },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color:
                                        _pages.length <= 1
                                            ? scheme.outline
                                            : scheme.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      bottomNavigationBar:
          _source == null
              ? null
              : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    onPressed: () {
                      final stem = p.basenameWithoutExtension(_source!.name);
                      promptAndSavePdf(
                        context,
                        suggestedName: '${stem}_organized',
                        buildBytes:
                            () => _tools.organizePages(_source!.bytes, _pages),
                      );
                    },
                    icon: const Icon(Icons.save_alt_rounded),
                    label: Text('Save Organized PDF (${_pages.length} pages)'),
                  ),
                ),
              ),
    );
  }
}
