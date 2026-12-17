import 'package:flutter/material.dart';
import 'package:pdf_creator/data/services/pdf_generator_service.dart';
import 'package:pdf_creator/domain/models/document_block.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';
import 'package:pdf_creator/domain/models/pdf_template_models.dart';
import 'package:pdf_creator/ui/core/widgets/page_controls_sheet.dart';
import 'package:pdf_creator/ui/core/widgets/pdf_export_dialogs.dart';
import 'package:pdf_creator/ui/features/studio/document_studio_screen.dart';
import 'package:pdf_creator/ui/view_models/studio_view_model.dart';
import 'package:provider/provider.dart';

class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({super.key, required this.kind});

  final PdfTemplateKind kind;

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  final PdfGeneratorService _generator = PdfGeneratorService();
  late PdfPageConfig _config;

  // Invoice controllers
  final _invNo = TextEditingController(text: 'INV-2026-001');
  final _invIssue = TextEditingController(text: '2026-12-15');
  final _invDue = TextEditingController(text: '2026-12-30');
  final _invSender = TextEditingController(text: 'Acme Studio LLC');
  final _invSenderMeta = TextEditingController(
    text: 'hello@acmestudio.io • +1 (555) 014-8899',
  );
  final _invClient = TextEditingController(text: 'Globex Corporation');
  final _invClientMeta = TextEditingController(
    text: 'accounts@globex.example • San Francisco, CA',
  );
  final _invCurrency = TextEditingController(text: r'$');
  final _invTax = TextEditingController(text: '10');
  final _invDiscount = TextEditingController(text: '0');
  final _invNotes = TextEditingController(
    text: 'Thank you for your business! Please remit payment by due date.',
  );
  final _invQr = TextEditingController(
    text: 'https://pay.example.com/inv/INV-2026-001',
  );
  final List<InvoiceLineItem> _invoiceItems = [
    const InvoiceLineItem(
      description: 'Product UI/UX Redesign & Design System',
      quantity: 1,
      unitPrice: 1200,
    ),
    const InvoiceLineItem(
      description: 'Cross-Platform Mobile App Engineering',
      quantity: 2,
      unitPrice: 850,
    ),
  ];

  // Receipt controllers
  final _rcpNo = TextEditingController(text: 'RCP-9042');
  final _rcpDate = TextEditingController(text: '2026-12-15');
  final _rcpMerchant = TextEditingController(text: 'Acme Studio LLC');
  final _rcpFrom = TextEditingController(text: 'Jordan Rivera');
  final _rcpMethod = TextEditingController(text: 'Card •••• 4242');
  final _rcpAmount = TextEditingController(text: '450.00');
  final _rcpDesc = TextEditingController(
    text: 'Annual Pro Subscription & Onboarding Package',
  );
  final _rcpVerify = TextEditingController(text: 'VERIFIED-RCP-9042');

  // Resume controllers
  final _resName = TextEditingController(text: 'Alex Morgan');
  final _resRole = TextEditingController(
    text: 'Senior Flutter & Mobile Architect',
  );
  final _resContact = TextEditingController(
    text: 'alex.morgan@example.com • +1 (555) 234-5678 • Remote',
  );
  final _resSummary = TextEditingController(
    text:
        'Product-minded mobile engineer with 7+ years designing high-craft '
        'cross-platform applications, offline-first architectures, and developer tooling.',
  );
  final _resExp = TextEditingController(
    text:
        'Lead Mobile Engineer — NovaTech (2023–Present): Spearheaded Flutter design system and cut build times by 40%.\n'
        'Senior Software Engineer — CloudScale (2020–2023): Delivered document automation suite serving 250k+ monthly active users.',
  );
  final _resSkills = TextEditingController(
    text:
        'Flutter & Dart 3\nClean Architecture / MVVM\nPDF & Graphics Rendering\nCI/CD & Automated Testing',
  );
  final _resEdu = TextEditingController(
    text: 'B.S. in Computer Science — State University of Technology',
  );
  final _resUrl = TextEditingController(
    text: 'https://github.com/sivaprasadnk',
  );

  // Meeting notes controllers
  final _mtgTitle = TextEditingController(
    text: 'Q4 Product Launch Readiness Review',
  );
  final _mtgDate = TextEditingController(text: '2026-12-15');
  final _mtgPeople = TextEditingController(
    text: 'Product, Design, Mobile Engineering, QA',
  );
  final _mtgSummary = TextEditingController(
    text:
        'Aligned on release milestones, finalized PDF Studio UX requirements, and assigned rollout owners.',
  );
  final _mtgDecisions = TextEditingController(
    text:
        'Ship Material 3 light and dark themes in v2.0\n'
        'Bundle offline TTF fonts for deterministic PDF rendering\n'
        'Include AES-256 PDF password protection in Tools suite',
  );
  final _mtgActions = TextEditingController(
    text:
        'Finalize regression test suite | Engineering | Dec 18\n'
        'Prepare Play Store screenshots | Design | Dec 20\n'
        'Publish v2.0 release build | Release Lead | Dec 22',
  );

  @override
  void initState() {
    super.initState();
    _config = PdfPageConfig(accentColorValue: widget.kind.accentHex);
  }

  @override
  void dispose() {
    for (final c in [
      _invNo,
      _invIssue,
      _invDue,
      _invSender,
      _invSenderMeta,
      _invClient,
      _invClientMeta,
      _invCurrency,
      _invTax,
      _invDiscount,
      _invNotes,
      _invQr,
      _rcpNo,
      _rcpDate,
      _rcpMerchant,
      _rcpFrom,
      _rcpMethod,
      _rcpAmount,
      _rcpDesc,
      _rcpVerify,
      _resName,
      _resRole,
      _resContact,
      _resSummary,
      _resExp,
      _resSkills,
      _resEdu,
      _resUrl,
      _mtgTitle,
      _mtgDate,
      _mtgPeople,
      _mtgSummary,
      _mtgDecisions,
      _mtgActions,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _resolvedTitle() {
    return switch (widget.kind) {
      PdfTemplateKind.invoice => 'Invoice_${_invNo.text.trim()}',
      PdfTemplateKind.receipt => 'Receipt_${_rcpNo.text.trim()}',
      PdfTemplateKind.resume => 'Resume_${_resName.text.trim()}',
      PdfTemplateKind.meetingNotes => _mtgTitle.text.trim(),
    };
  }

  List<DocumentBlock> _buildBlocks() {
    switch (widget.kind) {
      case PdfTemplateKind.invoice:
        return InvoiceTemplateData(
          invoiceNumber: _invNo.text,
          issueDate: _invIssue.text,
          dueDate: _invDue.text,
          senderName: _invSender.text,
          senderDetails: _invSenderMeta.text,
          clientName: _invClient.text,
          clientDetails: _invClientMeta.text,
          currencySymbol: _invCurrency.text.isEmpty ? r'$' : _invCurrency.text,
          taxPercent: double.tryParse(_invTax.text) ?? 0.0,
          discountAmount: double.tryParse(_invDiscount.text) ?? 0.0,
          items: _invoiceItems,
          notes: _invNotes.text,
          paymentQrPayload: _invQr.text,
        ).toStudioBlocks();
      case PdfTemplateKind.receipt:
        return ReceiptTemplateData(
          receiptNumber: _rcpNo.text,
          paymentDate: _rcpDate.text,
          merchantName: _rcpMerchant.text,
          receivedFrom: _rcpFrom.text,
          paymentMethod: _rcpMethod.text,
          amountPaid: double.tryParse(_rcpAmount.text) ?? 0.0,
          forDescription: _rcpDesc.text,
          verificationCode: _rcpVerify.text,
        ).toStudioBlocks();
      case PdfTemplateKind.resume:
        return ResumeTemplateData(
          fullName: _resName.text,
          jobTitle: _resRole.text,
          contactLine: _resContact.text,
          summary: _resSummary.text,
          experienceItems: _resExp.text.split('\n'),
          skills: _resSkills.text.split('\n'),
          educationItems: _resEdu.text.split('\n'),
          portfolioUrl: _resUrl.text,
        ).toStudioBlocks();
      case PdfTemplateKind.meetingNotes:
        final rows = <List<String>>[];
        for (final line in _mtgActions.text.split('\n')) {
          if (line.trim().isEmpty) continue;
          final parts = line.split('|').map((e) => e.trim()).toList();
          while (parts.length < 3) {
            parts.add('');
          }
          rows.add(parts.sublist(0, 3));
        }
        return MeetingNotesTemplateData(
          title: _mtgTitle.text,
          date: _mtgDate.text,
          attendees: _mtgPeople.text,
          summary: _mtgSummary.text,
          keyDecisions: _mtgDecisions.text.split('\n'),
          actionRows: rows,
        ).toStudioBlocks();
    }
  }

  Future<void> _addOrEditInvoiceLine({int? index}) async {
    final existing = index != null ? _invoiceItems[index] : null;
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final qtyCtrl = TextEditingController(
      text: (existing?.quantity ?? 1).toString(),
    );
    final priceCtrl = TextEditingController(
      text: (existing?.unitPrice ?? 100).toString(),
    );

    final result = await showDialog<InvoiceLineItem>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(index == null ? 'Add Line Item' : 'Edit Line Item'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Qty'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Unit Price',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop(
                    InvoiceLineItem(
                      description:
                          descCtrl.text.trim().isEmpty
                              ? 'Service Item'
                              : descCtrl.text.trim(),
                      quantity: double.tryParse(qtyCtrl.text) ?? 1,
                      unitPrice: double.tryParse(priceCtrl.text) ?? 0,
                    ),
                  );
                },
                child: const Text('Save'),
              ),
            ],
          ),
    );

    if (result != null && mounted) {
      setState(() {
        if (index == null) {
          _invoiceItems.add(result);
        } else {
          _invoiceItems[index] = result;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.kind.title} Builder'),
        actions: [
          IconButton(
            tooltip: 'Page Controls',
            onPressed: () async {
              final next = await showPageControlsSheet(
                context,
                initialConfig: _config,
              );
              if (next != null) setState(() => _config = next);
            },
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            tooltip: 'Preview PDF',
            onPressed: () {
              showLivePdfPreviewModal(
                context,
                title: _resolvedTitle(),
                buildPreviewBytes:
                    () => _generator.generateStudioDocument(
                      title: _resolvedTitle(),
                      blocks: _buildBlocks(),
                      config: _config,
                      applyExportPassword: false,
                    ),
              );
            },
            icon: const Icon(Icons.visibility_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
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
          const SizedBox(height: 14),
          ...switch (widget.kind) {
            PdfTemplateKind.invoice => _buildInvoiceFields(),
            PdfTemplateKind.receipt => _buildReceiptFields(),
            PdfTemplateKind.resume => _buildResumeFields(),
            PdfTemplateKind.meetingNotes => _buildMeetingFields(),
          },
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  context.read<StudioViewModel>().loadDraft(
                    title: _resolvedTitle(),
                    blocks: _buildBlocks(),
                    config: _config,
                  );
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const DocumentStudioScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Customize in Studio'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    promptAndSavePdf(
                      context,
                      suggestedName: _resolvedTitle(),
                      buildBytes:
                          () => _generator.generateStudioDocument(
                            title: _resolvedTitle(),
                            blocks: _buildBlocks(),
                            config: _config,
                          ),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('Save PDF'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildInvoiceFields() {
    return [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _invNo,
              decoration: const InputDecoration(labelText: 'Invoice #'),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 90,
            child: TextField(
              controller: _invCurrency,
              decoration: const InputDecoration(labelText: 'Currency'),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _invIssue,
              decoration: const InputDecoration(labelText: 'Issue Date'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _invDue,
              decoration: const InputDecoration(labelText: 'Due Date'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _invSender,
        decoration: const InputDecoration(labelText: 'From (Business / Name)'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _invSenderMeta,
        decoration: const InputDecoration(labelText: 'Sender Email / Phone'),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _invClient,
        decoration: const InputDecoration(labelText: 'Bill To (Client)'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _invClientMeta,
        decoration: const InputDecoration(
          labelText: 'Client Contact / Address',
        ),
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          const Text(
            'Line Items',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () => _addOrEditInvoiceLine(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Item'),
          ),
        ],
      ),
      for (var i = 0; i < _invoiceItems.length; i++)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(_invoiceItems[i].description),
            subtitle: Text(
              '${_invoiceItems[i].quantity} × ${_invCurrency.text}${_invoiceItems[i].unitPrice.toStringAsFixed(2)}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_invCurrency.text}${_invoiceItems[i].total.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                IconButton(
                  onPressed: () => _addOrEditInvoiceLine(index: i),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                ),
                if (_invoiceItems.length > 1)
                  IconButton(
                    onPressed: () => setState(() => _invoiceItems.removeAt(i)),
                    icon: const Icon(Icons.delete_outline, size: 18),
                  ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _invTax,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Tax (%)'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _invDiscount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Discount Amount'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _invNotes,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'Payment Terms & Notes'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _invQr,
        decoration: const InputDecoration(
          labelText: 'Payment Link / UPI QR (optional)',
          prefixIcon: Icon(Icons.qr_code_rounded),
        ),
      ),
    ];
  }

  List<Widget> _buildReceiptFields() {
    return [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _rcpNo,
              decoration: const InputDecoration(labelText: 'Receipt #'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _rcpDate,
              decoration: const InputDecoration(labelText: 'Payment Date'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _rcpMerchant,
        decoration: const InputDecoration(labelText: 'Issued By (Merchant)'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _rcpFrom,
        decoration: const InputDecoration(labelText: 'Received From'),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _rcpAmount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount Paid (\$)'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _rcpMethod,
              decoration: const InputDecoration(labelText: 'Payment Method'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _rcpDesc,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'For / Description'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _rcpVerify,
        decoration: const InputDecoration(
          labelText: 'Verification Code / QR Payload',
          prefixIcon: Icon(Icons.qr_code_rounded),
        ),
      ),
    ];
  }

  List<Widget> _buildResumeFields() {
    return [
      TextField(
        controller: _resName,
        decoration: const InputDecoration(labelText: 'Full Name'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _resRole,
        decoration: const InputDecoration(labelText: 'Professional Title'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _resContact,
        decoration: const InputDecoration(
          labelText: 'Contact Line (Email • Phone • Location)',
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _resSummary,
        minLines: 3,
        maxLines: 5,
        decoration: const InputDecoration(labelText: 'Professional Summary'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _resExp,
        minLines: 4,
        maxLines: 8,
        decoration: const InputDecoration(
          labelText: 'Experience Highlights (one bullet per line)',
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _resSkills,
        minLines: 3,
        maxLines: 6,
        decoration: const InputDecoration(
          labelText: 'Core Skills (one per line)',
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _resEdu,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'Education (one per line)',
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _resUrl,
        decoration: const InputDecoration(
          labelText: 'Portfolio / GitHub QR URL (optional)',
          prefixIcon: Icon(Icons.qr_code_rounded),
        ),
      ),
    ];
  }

  List<Widget> _buildMeetingFields() {
    return [
      TextField(
        controller: _mtgTitle,
        decoration: const InputDecoration(labelText: 'Report / Meeting Title'),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _mtgDate,
              decoration: const InputDecoration(labelText: 'Date'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _mtgPeople,
              decoration: const InputDecoration(labelText: 'Participants'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _mtgSummary,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'Executive Summary'),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _mtgDecisions,
        minLines: 3,
        maxLines: 6,
        decoration: const InputDecoration(
          labelText: 'Key Decisions (one per line)',
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _mtgActions,
        minLines: 3,
        maxLines: 6,
        decoration: const InputDecoration(
          labelText: 'Action Items (Task | Owner | Due Date)',
        ),
      ),
    ];
  }
}
