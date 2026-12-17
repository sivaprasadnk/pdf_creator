import 'package:flutter/material.dart';
import 'package:pdf_creator/data/services/pdf_tools_service.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';

class _MergeCandidate {
  const _MergeCandidate({required this.source, required this.pageCount});

  final PickedPdfSource source;
  final int pageCount;
}

class MergePdfScreen extends StatefulWidget {
  const MergePdfScreen({super.key});

  @override
  State<MergePdfScreen> createState() => _MergePdfScreenState();
}

class _MergePdfScreenState extends State<MergePdfScreen> {
  final PdfToolsService _tools = const PdfToolsService();
  final List<_MergeCandidate> _items = [];

  int get _totalPages => _items.fold(0, (sum, e) => sum + e.pageCount);

  Future<void> _addFiles() async {
    final picked = await pickMultiplePdfSources(context, allowMultiple: true);
    if (picked.isEmpty || !mounted) return;

    for (final src in picked) {
      final info = _tools.inspectPdf(src.bytes);
      if (info.requiresPassword) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Skipped "${src.name}" because it is password-protected. Unlock it first.',
            ),
          ),
        );
        continue;
      }
      if (!info.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not read "${src.name}".')),
        );
        continue;
      }
      _items.add(_MergeCandidate(source: src, pageCount: info.pageCount));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Merge PDFs'),
        actions: [
          if (_items.length >= 2)
            IconButton(
              tooltip: 'Preview Merged PDF',
              onPressed: () {
                showLivePdfPreviewModal(
                  context,
                  title: 'Merged PDF',
                  buildPreviewBytes:
                      () => _tools.mergePdfs(
                        _items.map((e) => e.source.bytes).toList(),
                      ),
                );
              },
              icon: const Icon(Icons.visibility_outlined),
            ),
        ],
      ),
      body:
          _items.isEmpty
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
                          Icons.call_merge_rounded,
                          size: 34,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Select 2 or More PDFs to Combine',
                        style: TextStyle(
                          fontFamily: 'Arvo',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Choose PDFs from your Saved Library or device storage, then drag to arrange their merge order.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _addFiles,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add PDF Files'),
                      ),
                    ],
                  ),
                ),
              )
              : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_stories_outlined,
                            size: 18,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${_items.length} files • $_totalPages total pages (drag to reorder)',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: _items.length,
                      onReorder: (oldIndex, newIndex) {
                        setState(() {
                          if (oldIndex < newIndex) newIndex -= 1;
                          final moved = _items.removeAt(oldIndex);
                          _items.insert(newIndex, moved);
                        });
                      },
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return Card(
                          key: ObjectKey(item),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: const Color(
                                0xFFDC2626,
                              ).withValues(alpha: 0.12),
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                            ),
                            title: Text(
                              item.source.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text('${item.pageCount} pages'),
                            trailing: IconButton(
                              onPressed:
                                  () => setState(() => _items.removeAt(index)),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: scheme.error,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      bottomNavigationBar:
          _items.isEmpty
              ? null
              : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _addFiles,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add More'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              _items.length < 2
                                  ? null
                                  : () {
                                    promptAndSavePdf(
                                      context,
                                      suggestedName: 'Merged_Document',
                                      buildBytes:
                                          () => _tools.mergePdfs(
                                            _items
                                                .map((e) => e.source.bytes)
                                                .toList(),
                                          ),
                                    );
                                  },
                          icon: const Icon(Icons.call_merge_rounded),
                          label: const Text('Merge & Save PDF'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
    );
  }
}
