import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf_creator/ui/core/widgets/page_controls_sheet.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';
import 'package:pdf_creator/ui/features/studio/widgets/studio_block_card.dart';
import 'package:pdf_creator/ui/view_models/studio_view_model.dart';
import 'package:provider/provider.dart';

class DocumentStudioScreen extends StatefulWidget {
  const DocumentStudioScreen({super.key});

  @override
  State<DocumentStudioScreen> createState() => _DocumentStudioScreenState();
}

class _DocumentStudioScreenState extends State<DocumentStudioScreen> {
  late final TextEditingController _titleCtrl;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final vm = context.read<StudioViewModel>();
    _titleCtrl = TextEditingController(text: vm.title);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndInsertImages(ImageSource source) async {
    final vm = context.read<StudioViewModel>();
    if (source == ImageSource.gallery) {
      final files = await _picker.pickMultiImage();
      if (files.isEmpty) return;
      final list = <Uint8List>[];
      for (final f in files) {
        list.add(await f.readAsBytes());
      }
      vm.addImages(list);
    } else {
      final captured = await _picker.pickImage(source: ImageSource.camera);
      if (captured == null) return;
      vm.addImages([await captured.readAsBytes()]);
    }
  }

  void _showAddBlockSheet() {
    final vm = context.read<StudioViewModel>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final items = <(IconData, String, String, VoidCallback)>[
          (
            Icons.title_rounded,
            'Heading',
            'Section or page title (H1, H2, H3)',
            () => vm.addHeading(),
          ),
          (
            Icons.notes_rounded,
            'Paragraph',
            'Rich body text with alignment & emphasis',
            () => vm.addParagraph(),
          ),
          (
            Icons.format_list_bulleted_rounded,
            'Bullet / Checklist',
            'Bullets, numbered steps, or checkboxes',
            () => vm.addBulletList(),
          ),
          (
            Icons.photo_library_outlined,
            'Image from Gallery',
            'Embed 1 or multiple photos with captions',
            () => _pickAndInsertImages(ImageSource.gallery),
          ),
          (
            Icons.photo_camera_outlined,
            'Capture Camera Photo',
            'Snap a photo directly into the document',
            () => _pickAndInsertImages(ImageSource.camera),
          ),
          (
            Icons.table_chart_outlined,
            'Data Table',
            'Structured columns and striped rows',
            () => vm.addTable(),
          ),
          (
            Icons.qr_code_2_rounded,
            'QR Code or Barcode',
            'Vector QR, Code-128, EAN-13, or PDF417',
            () => vm.addQrBarcode(),
          ),
          (
            Icons.campaign_outlined,
            'Callout / Highlight Box',
            'Info, tip, warning, or urgent banner',
            () => vm.addCallout(),
          ),
          (
            Icons.view_list_outlined,
            'Key–Value Metadata',
            'Clean 2-column summary box',
            () => vm.addKeyValue(),
          ),
          (
            Icons.horizontal_rule_rounded,
            'Divider Line',
            'Visual separator between sections',
            () => vm.addDivider(),
          ),
          (
            Icons.insert_page_break_outlined,
            'Page Break',
            'Force subsequent content onto a new page',
            () => vm.addPageBreak(),
          ),
        ];

        return SafeArea(
          child: ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            itemCount: items.length,
            itemBuilder: (ctx, i) {
              final item = items[i];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(ctx).colorScheme.primaryContainer,
                  child: Icon(
                    item.$1,
                    size: 20,
                    color: Theme.of(ctx).colorScheme.primary,
                  ),
                ),
                title: Text(
                  item.$2,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(item.$3),
                onTap: () {
                  Navigator.of(ctx).pop();
                  item.$4();
                },
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StudioViewModel>();
    if (_titleCtrl.text != vm.title &&
        !FocusScope.of(context).hasPrimaryFocus) {
      // Keep controller aligned if draft was loaded from a template.
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Studio'),
        actions: [
          IconButton(
            tooltip: 'Page & Export Controls',
            onPressed: () async {
              final updated = await showPageControlsSheet(
                context,
                initialConfig: vm.pageConfig,
              );
              if (updated != null) {
                vm.updatePageConfig(updated);
              }
            },
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            tooltip: 'Live PDF Preview',
            onPressed: () {
              showLivePdfPreviewModal(
                context,
                title: vm.title,
                buildPreviewBytes:
                    () => vm.buildPdfBytes(applyExportPassword: false),
              );
            },
            icon: const Icon(Icons.visibility_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Document Title / Filename',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                  onChanged: vm.updateTitle,
                ),
                const SizedBox(height: 8),
                PageConfigSummaryBar(
                  config: vm.pageConfig,
                  onTapConfigure: () async {
                    final updated = await showPageControlsSheet(
                      context,
                      initialConfig: vm.pageConfig,
                    );
                    if (updated != null) {
                      vm.updatePageConfig(updated);
                    }
                  },
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _QuickAddChip(
                  icon: Icons.title_rounded,
                  label: 'Heading',
                  onTap: vm.addHeading,
                ),
                _QuickAddChip(
                  icon: Icons.notes_rounded,
                  label: 'Paragraph',
                  onTap: vm.addParagraph,
                ),
                _QuickAddChip(
                  icon: Icons.format_list_bulleted_rounded,
                  label: 'List',
                  onTap: vm.addBulletList,
                ),
                _QuickAddChip(
                  icon: Icons.image_outlined,
                  label: 'Image',
                  onTap: () => _pickAndInsertImages(ImageSource.gallery),
                ),
                _QuickAddChip(
                  icon: Icons.table_chart_outlined,
                  label: 'Table',
                  onTap: vm.addTable,
                ),
                _QuickAddChip(
                  icon: Icons.qr_code_2_rounded,
                  label: 'QR / Barcode',
                  onTap: vm.addQrBarcode,
                ),
                _QuickAddChip(
                  icon: Icons.campaign_outlined,
                  label: 'Callout',
                  onTap: vm.addCallout,
                ),
                _QuickAddChip(
                  icon: Icons.add_circle_outline_rounded,
                  label: 'More Blocks',
                  onTap: _showAddBlockSheet,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child:
                vm.blocks.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.post_add_rounded,
                            size: 54,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No blocks yet — tap + Add Block below',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    )
                    : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                      buildDefaultDragHandles: false,
                      itemCount: vm.blocks.length,
                      onReorder: vm.reorderBlocks,
                      itemBuilder: (context, index) {
                        final block = vm.blocks[index];
                        return StudioBlockCard(
                          key: ValueKey(block.id),
                          index: index,
                          block: block,
                          onChanged:
                              (updated) => vm.updateBlock(block.id, updated),
                          onDuplicate: () => vm.duplicateBlock(block.id),
                          onDelete: () {
                            final removed = vm.removeBlock(block.id);
                            if (removed == null) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Removed ${removed.block.typeLabel}',
                                ),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  onPressed: () {
                                    vm.restoreBlock(
                                      removed.index,
                                      removed.block,
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            border: Border(
              top: BorderSide(
                color: Theme.of(
                  context,
                ).colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: _showAddBlockSheet,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Block'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    promptAndSavePdf(
                      context,
                      suggestedName:
                          vm.title.trim().isEmpty
                              ? 'Studio_Document'
                              : vm.title,
                      buildBytes: () => vm.buildPdfBytes(),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('Export PDF'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAddChip extends StatelessWidget {
  const _QuickAddChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        onPressed: onTap,
      ),
    );
  }
}
