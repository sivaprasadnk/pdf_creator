import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf_creator/data/services/pdf_generator_service.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';
import 'package:pdf_creator/ui/core/widgets/page_controls_sheet.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';
import 'package:pdf_creator/ui/view_models/app_settings_view_model.dart';
import 'package:provider/provider.dart';

class ImagesToPdfScreen extends StatefulWidget {
  const ImagesToPdfScreen({super.key, this.initialSource});

  final ImageSource? initialSource;

  @override
  State<ImagesToPdfScreen> createState() => _ImagesToPdfScreenState();
}

class _ImagesToPdfScreenState extends State<ImagesToPdfScreen> {
  final ImagePicker _picker = ImagePicker();
  final PdfGeneratorService _generator = PdfGeneratorService();
  final List<ImagePageEntry> _images = [];

  late PdfPageConfig _config;
  int _imagesPerPage = 1;
  bool _coverFit = false;
  bool _didAutoLaunch = false;

  @override
  void initState() {
    super.initState();
    _config = context.read<AppSettingsViewModel>().defaultPageConfig;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_didAutoLaunch && widget.initialSource != null) {
        _didAutoLaunch = true;
        _pickImages(widget.initialSource!);
      }
    });
  }

  Future<void> _pickImages(ImageSource source) async {
    if (source == ImageSource.gallery) {
      final picked = await _picker.pickMultiImage();
      if (picked.isEmpty) return;
      for (final file in picked) {
        final bytes = await file.readAsBytes();
        _images.add(ImagePageEntry(bytes: bytes));
      }
    } else {
      final photo = await _picker.pickImage(source: ImageSource.camera);
      if (photo == null) return;
      _images.add(ImagePageEntry(bytes: await photo.readAsBytes()));
    }
    if (mounted) setState(() {});
  }

  Future<void> _editCaption(int index) async {
    final ctrl = TextEditingController(text: _images[index].caption);
    final updated = await showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Image #${index + 1} Caption'),
            content: TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Optional caption below image',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(ctrl.text),
                child: const Text('Save'),
              ),
            ],
          ),
    );
    if (updated != null && mounted) {
      setState(() {
        _images[index] = _images[index].copyWith(caption: updated);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Images to PDF'),
        actions: [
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
          if (_images.isNotEmpty)
            IconButton(
              tooltip: 'Preview PDF',
              onPressed: () {
                showLivePdfPreviewModal(
                  context,
                  title: 'Images PDF',
                  buildPreviewBytes:
                      () => _generator.generateImagesPdf(
                        title: 'Images PDF',
                        images: _images,
                        config: _config,
                        imagesPerPage: _imagesPerPage,
                        coverFit: _coverFit,
                        applyExportPassword: false,
                      ),
                );
              },
              icon: const Icon(Icons.visibility_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 1, label: Text('1 / page')),
                          ButtonSegment(value: 2, label: Text('2-Up')),
                          ButtonSegment(value: 4, label: Text('4-Grid')),
                        ],
                        selected: {_imagesPerPage},
                        onSelectionChanged: (s) {
                          setState(() => _imagesPerPage = s.first);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilterChip(
                      label: Text(_coverFit ? 'Fill' : 'Fit'),
                      selected: _coverFit,
                      onSelected: (v) => setState(() => _coverFit = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child:
                _images.isEmpty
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
                                Icons.collections_outlined,
                                size: 34,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Add Photos or Scanned Pages',
                              style: TextStyle(
                                fontFamily: 'Arvo',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Select multiple gallery images or snap with camera, then drag to reorder, rotate, or add captions.',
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
                                  onPressed:
                                      () => _pickImages(ImageSource.gallery),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                  ),
                                  label: const Text('Pick from Gallery'),
                                ),
                                OutlinedButton.icon(
                                  onPressed:
                                      () => _pickImages(ImageSource.camera),
                                  icon: const Icon(Icons.photo_camera_outlined),
                                  label: const Text('Camera'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                    : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: _images.length,
                      onReorder: (oldIndex, newIndex) {
                        setState(() {
                          if (oldIndex < newIndex) newIndex -= 1;
                          final item = _images.removeAt(oldIndex);
                          _images.insert(newIndex, item);
                        });
                      },
                      itemBuilder: (context, index) {
                        final entry = _images[index];
                        return Card(
                          key: ObjectKey(entry),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                width: 58,
                                height: 58,
                                child: RotatedBox(
                                  quarterTurns: entry.quarterTurns,
                                  child: Image.memory(
                                    entry.bytes,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              'Page Image #${index + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              entry.caption.isEmpty
                                  ? 'Tap caption icon to add label'
                                  : entry.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Rotate 90°',
                                  onPressed: () {
                                    setState(() {
                                      _images[index] = entry.copyWith(
                                        quarterTurns:
                                            (entry.quarterTurns + 1) % 4,
                                      );
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.rotate_right_rounded,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit caption',
                                  onPressed: () => _editCaption(index),
                                  icon: const Icon(
                                    Icons.subtitles_outlined,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove',
                                  onPressed: () {
                                    setState(() => _images.removeAt(index));
                                  },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: scheme.error,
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
          _images.isEmpty
              ? null
              : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Add Gallery Images',
                        onPressed: () => _pickImages(ImageSource.gallery),
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Take Photo',
                        onPressed: () => _pickImages(ImageSource.camera),
                        icon: const Icon(Icons.add_a_photo_outlined),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            promptAndSavePdf(
                              context,
                              suggestedName:
                                  'Scan_${DateTime.now().millisecondsSinceEpoch}',
                              buildBytes:
                                  () => _generator.generateImagesPdf(
                                    title: 'Scanned Images',
                                    images: _images,
                                    config: _config,
                                    imagesPerPage: _imagesPerPage,
                                    coverFit: _coverFit,
                                  ),
                            );
                          },
                          icon: const Icon(Icons.picture_as_pdf_rounded),
                          label: Text('Create PDF (${_images.length})'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
    );
  }
}
