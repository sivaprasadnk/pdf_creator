import 'package:pdf_creator/domain/models/document_block.dart';
import 'package:pdf_creator/domain/models/pdf_page_config.dart';

enum PdfTemplateKind {
  invoice(
    'Invoice',
    'Itemized billing invoice with tax, totals, and payment QR',
    0xFF4F46E5,
  ),
  receipt(
    'Payment Receipt',
    'Clean proof-of-payment receipt with transaction badge & verification QR',
    0xFF059669,
  ),
  resume(
    'Modern Resume',
    'Structured professional CV with summary, experience, education & skills',
    0xFF0284C7,
  ),
  meetingNotes(
    'Meeting & Report',
    'Executive notes with attendees, agenda, decisions & action items table',
    0xFF7C3AED,
  );

  const PdfTemplateKind(this.title, this.subtitle, this.accentHex);
  final String title;
  final String subtitle;
  final int accentHex;
}

class InvoiceLineItem {
  const InvoiceLineItem({
    required this.description,
    required this.quantity,
    required this.unitPrice,
  });

  final String description;
  final double quantity;
  final double unitPrice;

  double get total => quantity * unitPrice;

  InvoiceLineItem copyWith({
    String? description,
    double? quantity,
    double? unitPrice,
  }) {
    return InvoiceLineItem(
      description: description ?? this.description,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}

class InvoiceTemplateData {
  const InvoiceTemplateData({
    this.invoiceNumber = 'INV-2026-001',
    this.issueDate = '2026-12-15',
    this.dueDate = '2026-12-30',
    this.senderName = 'Acme Studio LLC',
    this.senderDetails = 'hello@acmestudio.io • +1 (555) 014-8899',
    this.clientName = 'Globex Corporation',
    this.clientDetails = 'accounts@globex.example • San Francisco, CA',
    this.currencySymbol = r'$',
    this.taxPercent = 10.0,
    this.discountAmount = 0.0,
    this.items = const [
      InvoiceLineItem(
        description: 'Product UI/UX Redesign & Design System',
        quantity: 1,
        unitPrice: 1200,
      ),
      InvoiceLineItem(
        description: 'Cross-Platform Mobile App Engineering',
        quantity: 2,
        unitPrice: 850,
      ),
    ],
    this.notes =
        'Thank you for your business! Please remit payment by due date.',
    this.paymentQrPayload = 'https://pay.example.com/inv/INV-2026-001',
  });

  final String invoiceNumber;
  final String issueDate;
  final String dueDate;
  final String senderName;
  final String senderDetails;
  final String clientName;
  final String clientDetails;
  final String currencySymbol;
  final double taxPercent;
  final double discountAmount;
  final List<InvoiceLineItem> items;
  final String notes;
  final String paymentQrPayload;

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.total);
  double get discountedSubtotal =>
      (subtotal - discountAmount).clamp(0.0, double.infinity);
  double get taxAmount => discountedSubtotal * (taxPercent / 100.0);
  double get grandTotal => discountedSubtotal + taxAmount;

  String _money(double amount) => '$currencySymbol${amount.toStringAsFixed(2)}';

  List<DocumentBlock> toStudioBlocks() {
    var idx = 0;
    String nextId() => 'inv_${idx++}';

    final blocks = <DocumentBlock>[
      HeadingBlock(
        id: nextId(),
        text: 'INVOICE • $invoiceNumber',
        level: HeadingLevel.h1,
        showUnderline: true,
      ),
      KeyValueBlock(
        id: nextId(),
        entries: [
          KeyValueEntry(label: 'From', value: '$senderName ($senderDetails)'),
          KeyValueEntry(
            label: 'Bill To',
            value: '$clientName ($clientDetails)',
          ),
          KeyValueEntry(label: 'Issue Date', value: issueDate),
          KeyValueEntry(label: 'Due Date', value: dueDate),
        ],
      ),
      TableBlock(
        id: nextId(),
        headers: const ['Description', 'Qty', 'Unit Price', 'Line Total'],
        rows: [
          for (final item in items)
            [
              item.description,
              item.quantity.toStringAsFixed(
                item.quantity == item.quantity.roundToDouble() ? 0 : 2,
              ),
              _money(item.unitPrice),
              _money(item.total),
            ],
        ],
      ),
      KeyValueBlock(
        id: nextId(),
        entries: [
          KeyValueEntry(label: 'Subtotal', value: _money(subtotal)),
          if (discountAmount > 0)
            KeyValueEntry(
              label: 'Discount',
              value: '-${_money(discountAmount)}',
            ),
          KeyValueEntry(
            label: 'Tax (${taxPercent.toStringAsFixed(1)}%)',
            value: _money(taxAmount),
          ),
          KeyValueEntry(label: 'Total Due', value: _money(grandTotal)),
        ],
      ),
      if (notes.trim().isNotEmpty)
        CalloutBlock(
          id: nextId(),
          title: 'Payment Terms & Notes',
          text: notes.trim(),
          tone: CalloutTone.info,
        ),
      if (paymentQrPayload.trim().isNotEmpty)
        QrBarcodeBlock(
          id: nextId(),
          data: paymentQrPayload.trim(),
          label: 'Scan to Pay ($invoiceNumber)',
          size: 96,
          align: BlockTextAlign.right,
        ),
    ];
    return blocks;
  }

  PdfPageConfig get defaultConfig =>
      PdfPageConfig(accentColorValue: PdfTemplateKind.invoice.accentHex);
}

class ReceiptTemplateData {
  const ReceiptTemplateData({
    this.receiptNumber = 'RCP-9042',
    this.paymentDate = '2026-12-15',
    this.merchantName = 'Acme Studio LLC',
    this.receivedFrom = 'Jordan Rivera',
    this.paymentMethod = 'Card •••• 4242',
    this.currencySymbol = r'$',
    this.amountPaid = 450.00,
    this.forDescription = 'Annual Pro Subscription & Onboarding Package',
    this.verificationCode = 'VERIFIED-RCP-9042',
  });

  final String receiptNumber;
  final String paymentDate;
  final String merchantName;
  final String receivedFrom;
  final String paymentMethod;
  final String currencySymbol;
  final double amountPaid;
  final String forDescription;
  final String verificationCode;

  List<DocumentBlock> toStudioBlocks() {
    var idx = 0;
    String nextId() => 'rcp_${idx++}';
    final formattedAmount = '$currencySymbol${amountPaid.toStringAsFixed(2)}';

    return [
      HeadingBlock(
        id: nextId(),
        text: 'PAYMENT RECEIPT',
        level: HeadingLevel.h1,
        showUnderline: true,
      ),
      CalloutBlock(
        id: nextId(),
        title: 'PAID IN FULL • $formattedAmount',
        text: 'Receipt $receiptNumber issued by $merchantName on $paymentDate.',
        tone: CalloutTone.success,
      ),
      KeyValueBlock(
        id: nextId(),
        entries: [
          KeyValueEntry(label: 'Receipt Number', value: receiptNumber),
          KeyValueEntry(label: 'Issued By', value: merchantName),
          KeyValueEntry(label: 'Received From', value: receivedFrom),
          KeyValueEntry(label: 'Payment Date', value: paymentDate),
          KeyValueEntry(label: 'Payment Method', value: paymentMethod),
          KeyValueEntry(label: 'Description', value: forDescription),
          KeyValueEntry(label: 'Amount Paid', value: formattedAmount),
        ],
      ),
      if (verificationCode.trim().isNotEmpty)
        QrBarcodeBlock(
          id: nextId(),
          data: verificationCode.trim(),
          label: 'Receipt Verification QR',
          size: 92,
        ),
    ];
  }

  PdfPageConfig get defaultConfig =>
      PdfPageConfig(accentColorValue: PdfTemplateKind.receipt.accentHex);
}

class ResumeTemplateData {
  const ResumeTemplateData({
    this.fullName = 'Alex Morgan',
    this.jobTitle = 'Senior Flutter & Mobile Architect',
    this.contactLine = 'alex.morgan@example.com • +1 (555) 234-5678 • Remote',
    this.summary =
        'Product-minded mobile engineer with 7+ years designing high-craft '
            'cross-platform applications, offline-first architectures, and developer tooling.',
    this.experienceItems = const [
      'Lead Mobile Engineer — NovaTech (2023–Present): Spearheaded Flutter design system and cut build times by 40%.',
      'Senior Software Engineer — CloudScale (2020–2023): Delivered document automation suite serving 250k+ monthly active users.',
    ],
    this.educationItems = const [
      'B.S. in Computer Science — State University of Technology',
    ],
    this.skills = const [
      'Flutter & Dart 3',
      'Clean Architecture / MVVM',
      'PDF & Graphics Rendering',
      'CI/CD & Automated Testing',
    ],
    this.portfolioUrl = 'https://github.com/sivaprasadnk',
  });

  final String fullName;
  final String jobTitle;
  final String contactLine;
  final String summary;
  final List<String> experienceItems;
  final List<String> educationItems;
  final List<String> skills;
  final String portfolioUrl;

  List<DocumentBlock> toStudioBlocks() {
    var idx = 0;
    String nextId() => 'res_${idx++}';

    return [
      HeadingBlock(id: nextId(), text: fullName, level: HeadingLevel.h1),
      ParagraphBlock(
        id: nextId(),
        text: '$jobTitle\n$contactLine',
        isBold: true,
      ),
      DividerBlock(id: nextId()),
      HeadingBlock(
        id: nextId(),
        text: 'Professional Summary',
        level: HeadingLevel.h2,
      ),
      ParagraphBlock(id: nextId(), text: summary),
      HeadingBlock(id: nextId(), text: 'Experience', level: HeadingLevel.h2),
      BulletListBlock(id: nextId(), items: experienceItems),
      HeadingBlock(id: nextId(), text: 'Core Skills', level: HeadingLevel.h2),
      BulletListBlock(id: nextId(), items: skills),
      HeadingBlock(id: nextId(), text: 'Education', level: HeadingLevel.h2),
      BulletListBlock(id: nextId(), items: educationItems),
      if (portfolioUrl.trim().isNotEmpty)
        QrBarcodeBlock(
          id: nextId(),
          data: portfolioUrl.trim(),
          label: 'Portfolio / GitHub',
          size: 82,
          align: BlockTextAlign.left,
        ),
    ];
  }

  PdfPageConfig get defaultConfig =>
      PdfPageConfig(accentColorValue: PdfTemplateKind.resume.accentHex);
}

class MeetingNotesTemplateData {
  const MeetingNotesTemplateData({
    this.title = 'Q4 Product Launch Readiness Review',
    this.date = '2026-12-15',
    this.attendees = 'Product, Design, Mobile Engineering, QA',
    this.summary =
        'Aligned on release milestones, finalized PDF Studio UX requirements, and assigned rollout owners.',
    this.keyDecisions = const [
      'Ship Material 3 light and dark themes in v2.0',
      'Bundle offline TTF fonts for deterministic PDF rendering',
      'Include AES-256 PDF password protection in Tools suite',
    ],
    this.actionRows = const [
      ['Finalize regression test suite', 'Engineering', 'Dec 18'],
      ['Prepare Play Store screenshots', 'Design', 'Dec 20'],
      ['Publish v2.0 release build', 'Release Lead', 'Dec 22'],
    ],
  });

  final String title;
  final String date;
  final String attendees;
  final String summary;
  final List<String> keyDecisions;
  final List<List<String>> actionRows;

  List<DocumentBlock> toStudioBlocks() {
    var idx = 0;
    String nextId() => 'mtg_${idx++}';

    return [
      HeadingBlock(
        id: nextId(),
        text: title,
        level: HeadingLevel.h1,
        showUnderline: true,
      ),
      KeyValueBlock(
        id: nextId(),
        entries: [
          KeyValueEntry(label: 'Date', value: date),
          KeyValueEntry(label: 'Participants', value: attendees),
        ],
      ),
      CalloutBlock(
        id: nextId(),
        title: 'Executive Summary',
        text: summary,
        tone: CalloutTone.info,
      ),
      HeadingBlock(id: nextId(), text: 'Key Decisions', level: HeadingLevel.h2),
      BulletListBlock(id: nextId(), items: keyDecisions, checklist: true),
      HeadingBlock(id: nextId(), text: 'Action Items', level: HeadingLevel.h2),
      TableBlock(
        id: nextId(),
        headers: const ['Action Item', 'Owner', 'Due Date'],
        rows: actionRows,
      ),
    ];
  }

  PdfPageConfig get defaultConfig =>
      PdfPageConfig(accentColorValue: PdfTemplateKind.meetingNotes.accentHex);
}
