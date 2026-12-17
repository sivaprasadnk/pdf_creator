import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:pdf_creator/data/services/pdf_tools_service.dart';
import 'package:pdf_creator/domain/models/document_block.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';
import 'package:pdf_creator/ui/features/studio/document_studio_screen.dart';
import 'package:pdf_creator/ui/view_models/studio_view_model.dart';
import 'package:provider/provider.dart';

class ExtractTextScreen extends StatefulWidget {
  const ExtractTextScreen({super.key, this.initialSource});

  final PickedPdfSource? initialSource;

  @override
  State<ExtractTextScreen> createState() => _ExtractTextScreenState();
}

class _ExtractTextScreenState extends State<ExtractTextScreen> {
  final PdfToolsService _tools = const PdfToolsService();

  PickedPdfSource? _source;
  List<String> _pagesText = const [];

  @override
  void initState() {
    super.initState();
    if (widget.initialSource != null) {
      _extractFrom(widget.initialSource!);
    }
  }

  Future<void> _pickAndExtract() async {
    final picked = await pickSinglePdfSource(context);
    if (picked == null || !mounted) return;
    _extractFrom(picked);
  }

  void _extractFrom(PickedPdfSource src) {
    try {
      final pages = _tools.extractTextByPage(src.bytes);
      setState(() {
        _source = src;
        _pagesText = pages;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to extract text: $e')));
    }
  }

  String get _combinedText =>
      _pagesText.where((t) => t.isNotEmpty).join('\n\n');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Extract Text'),
        actions: [
          if (_source != null)
            IconButton(
              tooltip: 'Pick another PDF',
              onPressed: _pickAndExtract,
              icon: const Icon(Icons.folder_open_rounded),
            ),
          if (_combinedText.isNotEmpty)
            IconButton(
              tooltip: 'Copy all text',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _combinedText));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied text to clipboard')),
                  );
                }
              },
              icon: const Icon(Icons.copy_all_rounded),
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
                          Icons.text_snippet_outlined,
                          size: 34,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Extract Text from Any PDF',
                        style: TextStyle(
                          fontFamily: 'Arvo',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pull out selectable text page-by-page to copy or edit inside Document Studio.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _pickAndExtract,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('Select PDF'),
                      ),
                    ],
                  ),
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                itemCount: _pagesText.length,
                itemBuilder: (context, index) {
                  final text = _pagesText[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Page ${index + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            text.isEmpty
                                ? '(No selectable text found on this page)'
                                : text,
                            style: TextStyle(
                              fontSize: 13.5,
                              color:
                                  text.isEmpty
                                      ? scheme.onSurfaceVariant
                                      : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      bottomNavigationBar:
          _combinedText.isEmpty
              ? null
              : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    onPressed: () {
                      final stem = p.basenameWithoutExtension(_source!.name);
                      final blocks = <DocumentBlock>[
                        HeadingBlock(id: 'h', text: stem),
                        for (var i = 0; i < _pagesText.length; i++)
                          if (_pagesText[i].isNotEmpty)
                            ParagraphBlock(id: 'p_$i', text: _pagesText[i]),
                      ];
                      context.read<StudioViewModel>().loadDraft(
                        title: '${stem}_edited',
                        blocks: blocks,
                      );
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => const DocumentStudioScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('Edit Extracted Text in Studio'),
                  ),
                ),
              ),
    );
  }
}
