import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:pdf_creator/domain/models/saved_pdf_document.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_thumbnail_card.dart';
import 'package:pdf_creator/ui/features/library/pdf_viewer_screen.dart';
import 'package:pdf_creator/ui/view_models/library_view_model.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final DateFormat _dateFmt = DateFormat('MMM d, yyyy • h:mm a');

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _importPdf(LibraryViewModel vm) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (files.isEmpty) return;
    for (final pf in files) {
      final bytes = await pf.readAsBytes();
      await vm.savePdf(bytes: bytes, suggestedName: pf.name);
    }
  }

  Future<void> _confirmDeleteSelected(LibraryViewModel vm) async {
    final count = vm.selectedPaths.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Delete PDFs?'),
            content: Text(
              'Permanently delete $count selected PDF${count == 1 ? '' : 's'} from your library?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
    );
    if (confirmed == true) {
      await vm.deleteSelected();
    }
  }

  Future<void> _promptRename(LibraryViewModel vm, SavedPdfDocument doc) async {
    final ctrl = TextEditingController(
      text: p.basenameWithoutExtension(doc.name),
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
                labelText: 'File Name',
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
                child: const Text('Save'),
              ),
            ],
          ),
    );
    if (newName != null && newName.isNotEmpty) {
      PdfFirstPageThumbnail.invalidate(doc.path);
      await vm.renameDocument(doc, newName);
    }
  }

  void _showDocActionsSheet(LibraryViewModel vm, SavedPdfDocument doc) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder:
          (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Color(0xFFDC2626),
                  ),
                  title: Text(
                    doc.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${doc.formattedSize} • ${_dateFmt.format(doc.modifiedAt)}',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.visibility_outlined),
                  title: const Text('Open in PDF Viewer'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PdfViewerScreen(document: doc),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: Icon(
                    doc.isFavorite
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                  ),
                  title: Text(
                    doc.isFavorite
                        ? 'Remove from Favorites'
                        : 'Add to Favorites',
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    vm.toggleFavorite(doc);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: const Text('Share PDF'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    SharePlus.instance.share(
                      ShareParams(files: [XFile(doc.path)]),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.drive_file_rename_outline),
                  title: const Text('Rename'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _promptRename(vm, doc);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: const Text('Duplicate'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    vm.duplicateDocument(doc);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: const Text('Open in External App'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    OpenFilex.open(doc.path);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(ctx).colorScheme.error,
                  ),
                  title: Text(
                    'Delete',
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    vm.deleteDocument(doc);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LibraryViewModel>();
    final docs = vm.filteredDocuments;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        if (vm.isSelectionMode)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: vm.clearSelection,
                  icon: const Icon(Icons.close_rounded),
                ),
                Expanded(
                  child: Text(
                    '${vm.selectedPaths.length} selected',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed: vm.selectAllVisible,
                  child: const Text('All'),
                ),
                IconButton(
                  tooltip: 'Share selected',
                  onPressed: () {
                    final files =
                        vm.selectedPaths.map((path) => XFile(path)).toList();
                    SharePlus.instance.share(ShareParams(files: files));
                  },
                  icon: const Icon(Icons.share_outlined),
                ),
                IconButton(
                  tooltip: 'Delete selected',
                  onPressed: () => _confirmDeleteSelected(vm),
                  icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        decoration: InputDecoration(
                          hintText: 'Search saved PDFs...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon:
                              vm.searchQuery.isNotEmpty
                                  ? IconButton(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      vm.setSearchQuery('');
                                    },
                                    icon: const Icon(Icons.clear_rounded),
                                  )
                                  : null,
                        ),
                        onChanged: vm.setSearchQuery,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Import PDF to Library',
                      onPressed: () => _importPdf(vm),
                      icon: const Icon(Icons.file_upload_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FilterChip(
                      avatar: Icon(
                        vm.favoritesOnly
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 16,
                      ),
                      label: const Text('Favorites'),
                      selected: vm.favoritesOnly,
                      onSelected: (_) => vm.toggleFavoritesOnly(),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<LibrarySortMode>(
                      initialValue: vm.sortMode,
                      onSelected: vm.setSortMode,
                      child: Chip(
                        avatar: const Icon(Icons.swap_vert_rounded, size: 17),
                        label: Text(vm.sortMode.label),
                      ),
                      itemBuilder:
                          (_) => [
                            for (final mode in LibrarySortMode.values)
                              PopupMenuItem(
                                value: mode,
                                child: Text(mode.label),
                              ),
                          ],
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip:
                          vm.isGridView ? 'Switch to List' : 'Switch to Grid',
                      onPressed: vm.toggleViewMode,
                      icon: Icon(
                        vm.isGridView
                            ? Icons.view_list_rounded
                            : Icons.grid_view_rounded,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        Expanded(
          child:
              vm.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : docs.isEmpty
                  ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: scheme.surfaceContainerHighest,
                            child: Icon(
                              Icons.folder_copy_outlined,
                              size: 32,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            vm.searchQuery.isNotEmpty || vm.favoritesOnly
                                ? 'No matching PDFs found'
                                : 'Your PDF Library is Empty',
                            style: const TextStyle(
                              fontFamily: 'Arvo',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Create a PDF in Studio or import existing PDFs to view, organize, watermark, and share them here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () => _importPdf(vm),
                            icon: const Icon(Icons.file_upload_outlined),
                            label: const Text('Import PDF'),
                          ),
                        ],
                      ),
                    ),
                  )
                  : RefreshIndicator(
                    onRefresh: vm.refresh,
                    child:
                        vm.isGridView
                            ? GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 230,
                                    mainAxisExtent: 220,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                final doc = docs[index];
                                final selected = vm.selectedPaths.contains(
                                  doc.path,
                                );
                                return _GridPdfCard(
                                  doc: doc,
                                  selected: selected,
                                  dateLabel: _dateFmt.format(doc.modifiedAt),
                                  onTap: () {
                                    if (vm.isSelectionMode) {
                                      vm.toggleSelection(doc.path);
                                    } else {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder:
                                              (_) => PdfViewerScreen(
                                                document: doc,
                                              ),
                                        ),
                                      );
                                    }
                                  },
                                  onLongPress:
                                      () => vm.toggleSelection(doc.path),
                                  onToggleFav: () => vm.toggleFavorite(doc),
                                  onMore: () => _showDocActionsSheet(vm, doc),
                                );
                              },
                            )
                            : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                final doc = docs[index];
                                final selected = vm.selectedPaths.contains(
                                  doc.path,
                                );
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    selected: selected,
                                    onTap: () {
                                      if (vm.isSelectionMode) {
                                        vm.toggleSelection(doc.path);
                                      } else {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder:
                                                (_) => PdfViewerScreen(
                                                  document: doc,
                                                ),
                                          ),
                                        );
                                      }
                                    },
                                    onLongPress:
                                        () => vm.toggleSelection(doc.path),
                                    leading: SizedBox(
                                      width: 44,
                                      height: 54,
                                      child: PdfFirstPageThumbnail(
                                        filePath: doc.path,
                                        borderRadius: 8,
                                      ),
                                    ),
                                    title: Text(
                                      doc.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${doc.formattedSize} • ${_dateFmt.format(doc.modifiedAt)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing:
                                        vm.isSelectionMode
                                            ? Checkbox(
                                              value: selected,
                                              onChanged:
                                                  (_) => vm.toggleSelection(
                                                    doc.path,
                                                  ),
                                            )
                                            : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  onPressed:
                                                      () => vm.toggleFavorite(
                                                        doc,
                                                      ),
                                                  icon: Icon(
                                                    doc.isFavorite
                                                        ? Icons.star_rounded
                                                        : Icons
                                                            .star_border_rounded,
                                                    color:
                                                        doc.isFavorite
                                                            ? Colors.amber
                                                            : null,
                                                  ),
                                                ),
                                                IconButton(
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  onPressed:
                                                      () =>
                                                          _showDocActionsSheet(
                                                            vm,
                                                            doc,
                                                          ),
                                                  icon: const Icon(
                                                    Icons.more_vert_rounded,
                                                  ),
                                                ),
                                              ],
                                            ),
                                  ),
                                );
                              },
                            ),
                  ),
        ),
      ],
    );
  }
}

class _GridPdfCard extends StatelessWidget {
  const _GridPdfCard({
    required this.doc,
    required this.selected,
    required this.dateLabel,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleFav,
    required this.onMore,
  });

  final SavedPdfDocument doc;
  final bool selected;
  final String dateLabel;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleFav;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: PdfFirstPageThumbnail(filePath: doc.path),
                    ),
                    Positioned(
                      top: 4,
                      left: 4,
                      child: InkWell(
                        onTap: onToggleFav,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: scheme.surface.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            doc.isFavorite
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 17,
                            color:
                                doc.isFavorite
                                    ? Colors.amber
                                    : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    if (selected)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: scheme.primary,
                          child: const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          doc.formattedSize,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: onMore,
                    icon: const Icon(Icons.more_vert_rounded, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
