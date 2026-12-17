import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:flutter/material.dart';
import 'package:pdf_creator/domain/models/document_block.dart';

class StudioBlockCard extends StatelessWidget {
  const StudioBlockCard({
    super.key,
    required this.index,
    required this.block,
    required this.onChanged,
    required this.onDuplicate,
    required this.onDelete,
  });

  final int index;
  final DocumentBlock block;
  final ValueChanged<DocumentBlock> onChanged;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  IconData _iconForBlock(DocumentBlock b) {
    return switch (b) {
      HeadingBlock() => Icons.title_rounded,
      ParagraphBlock() => Icons.notes_rounded,
      BulletListBlock() =>
        b.checklist
            ? Icons.checklist_rounded
            : (b.ordered
                ? Icons.format_list_numbered_rounded
                : Icons.format_list_bulleted_rounded),
      ImageBlock() => Icons.image_outlined,
      TableBlock() => Icons.table_chart_outlined,
      QrBarcodeBlock() => Icons.qr_code_2_rounded,
      CalloutBlock() => Icons.campaign_outlined,
      KeyValueBlock() => Icons.view_list_outlined,
      DividerBlock() => Icons.horizontal_rule_rounded,
      PageBreakBlock() => Icons.insert_page_break_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.6,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(_iconForBlock(block), size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    block.typeLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Duplicate block',
                  onPressed: onDuplicate,
                  icon: const Icon(Icons.copy_rounded, size: 17),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Remove block',
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: scheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildEditorBody(context),
          ],
        ),
      ),
    );
  }

  Widget _buildEditorBody(BuildContext context) {
    final current = block;
    return switch (current) {
      HeadingBlock() => _HeadingEditor(block: current, onChanged: onChanged),
      ParagraphBlock() => _ParagraphEditor(
        block: current,
        onChanged: onChanged,
      ),
      BulletListBlock() => _BulletListEditor(
        block: current,
        onChanged: onChanged,
      ),
      ImageBlock() => _ImageBlockEditor(block: current, onChanged: onChanged),
      TableBlock() => _TableBlockEditor(block: current, onChanged: onChanged),
      QrBarcodeBlock() => _QrBlockEditor(block: current, onChanged: onChanged),
      CalloutBlock() => _CalloutEditor(block: current, onChanged: onChanged),
      KeyValueBlock() => _KeyValueEditor(block: current, onChanged: onChanged),
      DividerBlock() => _DividerEditor(block: current, onChanged: onChanged),
      PageBreakBlock() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Theme.of(
            context,
          ).colorScheme.secondaryContainer.withValues(alpha: 0.45),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.insert_page_break_outlined, size: 17),
            SizedBox(width: 8),
            Text(
              'Starts a new PDF page below this point',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    };
  }
}

class _HeadingEditor extends StatefulWidget {
  const _HeadingEditor({required this.block, required this.onChanged});
  final HeadingBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  State<_HeadingEditor> createState() => _HeadingEditorState();
}

class _HeadingEditorState extends State<_HeadingEditor> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.block.text);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _ctrl,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          decoration: const InputDecoration(hintText: 'Enter section heading'),
          onChanged: (v) => widget.onChanged(b.copyWith(text: v)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final lvl in HeadingLevel.values)
              ChoiceChip(
                label: Text(lvl.name.toUpperCase()),
                selected: b.level == lvl,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => widget.onChanged(b.copyWith(level: lvl)),
              ),
            FilterChip(
              label: const Text('Underline'),
              selected: b.showUnderline,
              visualDensity: VisualDensity.compact,
              onSelected: (v) => widget.onChanged(b.copyWith(showUnderline: v)),
            ),
            FilterChip(
              label: const Text('Accent Color'),
              selected: b.useAccentColor,
              visualDensity: VisualDensity.compact,
              onSelected:
                  (v) => widget.onChanged(b.copyWith(useAccentColor: v)),
            ),
            _AlignDropdown(
              value: b.align,
              onChanged: (a) => widget.onChanged(b.copyWith(align: a)),
            ),
          ],
        ),
      ],
    );
  }
}

class _ParagraphEditor extends StatefulWidget {
  const _ParagraphEditor({required this.block, required this.onChanged});
  final ParagraphBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  State<_ParagraphEditor> createState() => _ParagraphEditorState();
}

class _ParagraphEditorState extends State<_ParagraphEditor> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.block.text);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _ctrl,
          minLines: 3,
          maxLines: 10,
          decoration: const InputDecoration(
            hintText: 'Write paragraph content...',
          ),
          onChanged: (v) => widget.onChanged(b.copyWith(text: v)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              label: const Text('Bold'),
              selected: b.isBold,
              visualDensity: VisualDensity.compact,
              onSelected: (v) => widget.onChanged(b.copyWith(isBold: v)),
            ),
            FilterChip(
              label: const Text('Italic'),
              selected: b.isItalic,
              visualDensity: VisualDensity.compact,
              onSelected: (v) => widget.onChanged(b.copyWith(isItalic: v)),
            ),
            _AlignDropdown(
              value: b.align,
              onChanged: (a) => widget.onChanged(b.copyWith(align: a)),
            ),
          ],
        ),
      ],
    );
  }
}

class _BulletListEditor extends StatefulWidget {
  const _BulletListEditor({required this.block, required this.onChanged});
  final BulletListBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  State<_BulletListEditor> createState() => _BulletListEditorState();
}

class _BulletListEditorState extends State<_BulletListEditor> {
  late final TextEditingController _multilineCtrl;

  @override
  void initState() {
    super.initState();
    _multilineCtrl = TextEditingController(text: widget.block.items.join('\n'));
  }

  @override
  void dispose() {
    _multilineCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _multilineCtrl,
          minLines: 3,
          maxLines: 10,
          decoration: const InputDecoration(
            hintText: 'Enter one list item per line...',
            helperText: 'Each new line renders as a bullet / step in the PDF',
          ),
          onChanged: (v) {
            widget.onChanged(b.copyWith(items: v.split('\n')));
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Bullets'),
              selected: !b.ordered && !b.checklist,
              visualDensity: VisualDensity.compact,
              onSelected:
                  (_) => widget.onChanged(
                    b.copyWith(ordered: false, checklist: false),
                  ),
            ),
            ChoiceChip(
              label: const Text('Numbered'),
              selected: b.ordered && !b.checklist,
              visualDensity: VisualDensity.compact,
              onSelected:
                  (_) => widget.onChanged(
                    b.copyWith(ordered: true, checklist: false),
                  ),
            ),
            ChoiceChip(
              label: const Text('Checklist'),
              selected: b.checklist,
              visualDensity: VisualDensity.compact,
              onSelected:
                  (_) => widget.onChanged(
                    b.copyWith(ordered: false, checklist: true),
                  ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ImageBlockEditor extends StatefulWidget {
  const _ImageBlockEditor({required this.block, required this.onChanged});
  final ImageBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  State<_ImageBlockEditor> createState() => _ImageBlockEditorState();
}

class _ImageBlockEditorState extends State<_ImageBlockEditor> {
  late final TextEditingController _captionCtrl;

  @override
  void initState() {
    super.initState();
    _captionCtrl = TextEditingController(text: widget.block.caption);
  }

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 190),
            child: Center(child: Image.memory(b.bytes, fit: BoxFit.contain)),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _captionCtrl,
          decoration: const InputDecoration(
            labelText: 'Image Caption (optional)',
            prefixIcon: Icon(Icons.subtitles_outlined),
          ),
          onChanged: (v) => widget.onChanged(b.copyWith(caption: v)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Height in PDF:'),
            Expanded(
              child: Slider(
                value: b.maxHeight,
                min: 100,
                max: 480,
                divisions: 19,
                label: '${b.maxHeight.round()} pt',
                onChanged: (v) => widget.onChanged(b.copyWith(maxHeight: v)),
              ),
            ),
            _AlignDropdown(
              value: b.align,
              onChanged: (a) => widget.onChanged(b.copyWith(align: a)),
            ),
          ],
        ),
      ],
    );
  }
}

class _TableBlockEditor extends StatefulWidget {
  const _TableBlockEditor({required this.block, required this.onChanged});
  final TableBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  State<_TableBlockEditor> createState() => _TableBlockEditorState();
}

class _TableBlockEditorState extends State<_TableBlockEditor> {
  late final TextEditingController _headersCtrl;
  late final TextEditingController _rowsCtrl;

  @override
  void initState() {
    super.initState();
    _headersCtrl = TextEditingController(
      text: widget.block.headers.join(' | '),
    );
    _rowsCtrl = TextEditingController(
      text: widget.block.rows.map((r) => r.join(' | ')).join('\n'),
    );
  }

  @override
  void dispose() {
    _headersCtrl.dispose();
    _rowsCtrl.dispose();
    super.dispose();
  }

  void _sync() {
    final headers =
        _headersCtrl.text
            .split('|')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
    final colCount = headers.isEmpty ? 1 : headers.length;
    final rows = <List<String>>[];
    for (final line in _rowsCtrl.text.split('\n')) {
      if (line.trim().isEmpty) continue;
      final cells = line.split('|').map((e) => e.trim()).toList();
      while (cells.length < colCount) {
        cells.add('');
      }
      rows.add(cells.sublist(0, colCount));
    }
    widget.onChanged(
      widget.block.copyWith(
        headers: headers.isEmpty ? const ['Column'] : headers,
        rows: rows,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _headersCtrl,
          decoration: const InputDecoration(
            labelText: 'Columns (separate with | )',
            hintText: 'Item | Qty | Price',
          ),
          onChanged: (_) => _sync(),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _rowsCtrl,
          minLines: 3,
          maxLines: 8,
          decoration: const InputDecoration(
            labelText: 'Rows (one row per line, separate cells with | )',
            hintText: 'Design Sprint | 1 | \$1200',
          ),
          onChanged: (_) => _sync(),
        ),
      ],
    );
  }
}

class _QrBlockEditor extends StatefulWidget {
  const _QrBlockEditor({required this.block, required this.onChanged});
  final QrBarcodeBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  State<_QrBlockEditor> createState() => _QrBlockEditorState();
}

class _QrBlockEditorState extends State<_QrBlockEditor> {
  late final TextEditingController _dataCtrl;
  late final TextEditingController _labelCtrl;

  @override
  void initState() {
    super.initState();
    _dataCtrl = TextEditingController(text: widget.block.data);
    _labelCtrl = TextEditingController(text: widget.block.label);
  }

  @override
  void dispose() {
    _dataCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  bw.Barcode _uiBarcode(BarcodeSymbology s) {
    return switch (s) {
      BarcodeSymbology.qrCode => bw.Barcode.qrCode(),
      BarcodeSymbology.code128 => bw.Barcode.code128(),
      BarcodeSymbology.ean13 => bw.Barcode.ean13(),
      BarcodeSymbology.pdf417 => bw.Barcode.pdf417(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    final payload =
        b.data.trim().isEmpty ? 'https://example.com' : b.data.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  DropdownButtonFormField<BarcodeSymbology>(
                    initialValue: b.symbology,
                    decoration: const InputDecoration(labelText: 'Code Format'),
                    items: [
                      for (final s in BarcodeSymbology.values)
                        DropdownMenuItem(value: s, child: Text(s.label)),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        widget.onChanged(b.copyWith(symbology: val));
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _dataCtrl,
                    decoration: const InputDecoration(
                      labelText: 'URL, Text, or Code Value',
                    ),
                    onChanged: (v) => widget.onChanged(b.copyWith(data: v)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 88,
              height: 88,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black12),
              ),
              child: bw.BarcodeWidget(
                barcode: _uiBarcode(b.symbology),
                data: payload,
                drawText: false,
                errorBuilder:
                    (ctx, err) => const Center(
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orange,
                      ),
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Caption below code (optional)',
                ),
                onChanged: (v) => widget.onChanged(b.copyWith(label: v)),
              ),
            ),
            const SizedBox(width: 8),
            _AlignDropdown(
              value: b.align,
              onChanged: (a) => widget.onChanged(b.copyWith(align: a)),
            ),
          ],
        ),
      ],
    );
  }
}

class _CalloutEditor extends StatefulWidget {
  const _CalloutEditor({required this.block, required this.onChanged});
  final CalloutBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  State<_CalloutEditor> createState() => _CalloutEditorState();
}

class _CalloutEditorState extends State<_CalloutEditor> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.block.title);
    _textCtrl = TextEditingController(text: widget.block.text);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.block;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final tone in CalloutTone.values)
              ChoiceChip(
                label: Text(tone.label),
                selected: b.tone == tone,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => widget.onChanged(b.copyWith(tone: tone)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _titleCtrl,
          decoration: const InputDecoration(labelText: 'Callout Title'),
          onChanged: (v) => widget.onChanged(b.copyWith(title: v)),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _textCtrl,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(labelText: 'Callout Message'),
          onChanged: (v) => widget.onChanged(b.copyWith(text: v)),
        ),
      ],
    );
  }
}

class _KeyValueEditor extends StatefulWidget {
  const _KeyValueEditor({required this.block, required this.onChanged});
  final KeyValueBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  State<_KeyValueEditor> createState() => _KeyValueEditorState();
}

class _KeyValueEditorState extends State<_KeyValueEditor> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.block.entries
          .map((e) => '${e.label}: ${e.value}')
          .join('\n'),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      minLines: 2,
      maxLines: 7,
      decoration: const InputDecoration(
        labelText: 'Key : Value pairs (one per line)',
        hintText: 'Author: Jane Doe\nDate: 2026-12-15',
      ),
      onChanged: (raw) {
        final entries = <KeyValueEntry>[];
        for (final line in raw.split('\n')) {
          if (line.trim().isEmpty) continue;
          final idx = line.indexOf(':');
          if (idx == -1) {
            entries.add(KeyValueEntry(label: line.trim(), value: ''));
          } else {
            entries.add(
              KeyValueEntry(
                label: line.substring(0, idx).trim(),
                value: line.substring(idx + 1).trim(),
              ),
            );
          }
        }
        widget.onChanged(widget.block.copyWith(entries: entries));
      },
    );
  }
}

class _DividerEditor extends StatelessWidget {
  const _DividerEditor({required this.block, required this.onChanged});
  final DividerBlock block;
  final ValueChanged<DocumentBlock> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('Line Thickness', style: TextStyle(fontSize: 12.5)),
        Expanded(
          child: Slider(
            value: block.thickness,
            min: 0.5,
            max: 4.0,
            divisions: 7,
            label: '${block.thickness.toStringAsFixed(1)} pt',
            onChanged: (v) => onChanged(block.copyWith(thickness: v)),
          ),
        ),
      ],
    );
  }
}

class _AlignDropdown extends StatelessWidget {
  const _AlignDropdown({required this.value, required this.onChanged});
  final BlockTextAlign value;
  final ValueChanged<BlockTextAlign> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<BlockTextAlign>(
      value: value,
      underline: const SizedBox.shrink(),
      isDense: true,
      items: [
        for (final a in BlockTextAlign.values)
          DropdownMenuItem(
            value: a,
            child: Text(a.label, style: const TextStyle(fontSize: 12.5)),
          ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
