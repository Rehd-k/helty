import 'package:helty/src/core/utils/patient_display_name.dart';
import 'package:helty/src/printing/pdf/org_pdf_logo.dart';
import 'package:helty/src/billings/inpatient_charge_models.dart';
import 'package:helty/src/core/extensions/number.extention.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

String _formatPdfDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

/// Builds the inpatient bill invoice PDF for print / share.
///
/// [itemized] lists every charge. A summary lists each category once, with
/// its total and the amount paid.
Future<List<int>> buildInpatientInvoicePdf({
  required PdfPageFormat format,
  required String patientDisplayId,
  required String invoiceDisplayId,
  required String patientName,
  required List<ChargeItem> charges,
  required double totalCharges,
  required double totalPayments,
  required double balanceDue,
  required double walletBalance,
  required bool itemized,
  String? admissionDateLabel,
  String? dischargeDateLabel,
  List<String> wardStayLines = const [],
}) async {
  final logo = await loadOrgPdfLogo();

  final doc = pw.Document();
  final generatedAt = DateTime.now();
  final displayPatientName = patientName.trim().isEmpty
      ? 'Unknown patient'
      : displayedPersonName(patientName);
  final grouped = <ChargeCategory, List<ChargeItem>>{
    ChargeCategory.daily: [],
    ChargeCategory.pharmacy: [],
    ChargeCategory.lab: [],
    ChargeCategory.supplies: [],
    ChargeCategory.other: [],
  };
  for (final c in charges) {
    if (c.category == ChargeCategory.radiology) {
      grouped[ChargeCategory.lab]!.add(c);
    } else if (c.category == ChargeCategory.surgery) {
      grouped[ChargeCategory.other]!.add(c);
    } else {
      grouped.putIfAbsent(c.category, () => []).add(c);
    }
  }

  pw.Widget kv(String label, String value, {bool strong = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 92,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<pw.Widget> section(String title, List<ChargeItem> items) {
    final widgets = <pw.Widget>[
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromHex('#EEF2FF'),
          border: pw.Border.all(color: PdfColor.fromHex('#CBD5E1')),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Text(
          title,
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 10,
            color: PdfColor.fromHex('#1E3A8A'),
          ),
        ),
      ),
    ];

    if (items.isEmpty) {
      widgets.addAll([
        pw.Padding(
          padding: const pw.EdgeInsets.fromLTRB(6, 8, 6, 12),
          child: pw.Text(
            'No charges in this category.',
            style: pw.TextStyle(
              color: PdfColors.grey600,
              fontSize: 9,
              fontStyle: pw.FontStyle.italic,
            ),
          ),
        ),
      ]);
      return widgets;
    }

    widgets.add(pw.SizedBox(height: 6));
    widgets.add(
      pw.Table(
        border: pw.TableBorder.all(
          color: PdfColor.fromHex('#E2E8F0'),
          width: 0.5,
        ),
        columnWidths: {
          0: const pw.FlexColumnWidth(1.7),
          1: const pw.FlexColumnWidth(2.8),
          2: const pw.FlexColumnWidth(0.7),
          3: const pw.FlexColumnWidth(1.2),
          4: const pw.FlexColumnWidth(1.3),
          5: const pw.FlexColumnWidth(1.2),
          6: const pw.FlexColumnWidth(1.2),
        },
        children: [
          pw.TableRow(
            decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F8FAFC')),
            children:
                [
                      'Date',
                      'Description',
                      'Qty',
                      'Unit',
                      'Line Total',
                      'Paid',
                      'Due',
                    ]
                    .map(
                      (h) => pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          h,
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 8.5,
                          ),
                        ),
                      ),
                    )
                    .toList(),
          ),
          ...items.map(
            (item) => pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    item.printDateLabel,
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    item.description,
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    '${item.quantity}',
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    item.amount.toFinancial(isMoney: true),
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    item.displayLineTotal.toFinancial(isMoney: true),
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    item.amountPaid.toFinancial(isMoney: true),
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    item.lineAmountDue.toFinancial(isMoney: true),
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    widgets.addAll([
      pw.SizedBox(height: 5),
      pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Subtotal: ${chargeSectionTotal(items).toFinancial(isMoney: true)}   '
          'Paid: ${chargeSectionPaid(items).toFinancial(isMoney: true)}   '
          'Due: ${chargeSectionDue(items).toFinancial(isMoney: true)}',
          style: pw.TextStyle(fontSize: 8.8, fontWeight: pw.FontWeight.bold),
        ),
      ),
      pw.SizedBox(height: 12),
    ]);
    return widgets;
  }

  final categorySections = <(String, List<ChargeItem>)>[
    (
      chargeCategoryLabel(ChargeCategory.daily),
      grouped[ChargeCategory.daily] ?? const [],
    ),
    (
      chargeCategoryLabel(ChargeCategory.pharmacy),
      grouped[ChargeCategory.pharmacy] ?? const [],
    ),
    (
      chargeCategoryLabel(ChargeCategory.lab),
      grouped[ChargeCategory.lab] ?? const [],
    ),
    (
      chargeCategoryLabel(ChargeCategory.supplies),
      grouped[ChargeCategory.supplies] ?? const [],
    ),
    (
      chargeCategoryLabel(ChargeCategory.other),
      grouped[ChargeCategory.other] ?? const [],
    ),
  ];

  pw.Widget summaryCell(String text, {bool bold = false, bool end = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: pw.Align(
        alignment: end ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 9.5,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ),
    );
  }

  List<pw.Widget> summaryTable() {
    final rows = categorySections.where((row) => row.$2.isNotEmpty).toList();
    if (rows.isEmpty) {
      return [
        pw.Text(
          'No charges on this invoice.',
          style: pw.TextStyle(
            color: PdfColors.grey600,
            fontSize: 9,
            fontStyle: pw.FontStyle.italic,
          ),
        ),
      ];
    }
    final totalPaid = rows.fold<double>(
      0,
      (sum, row) => sum + chargeSectionPaid(row.$2),
    );
    final total = rows.fold<double>(
      0,
      (sum, row) => sum + chargeSectionTotal(row.$2),
    );
    return [
      pw.Table(
        border: pw.TableBorder.all(
          color: PdfColor.fromHex('#E2E8F0'),
          width: 0.5,
        ),
        columnWidths: const {
          0: pw.FlexColumnWidth(3),
          1: pw.FlexColumnWidth(1.4),
          2: pw.FlexColumnWidth(1.4),
        },
        children: [
          pw.TableRow(
            decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F8FAFC')),
            children: [
              summaryCell('Category', bold: true),
              summaryCell('Total', bold: true, end: true),
              summaryCell('Paid', bold: true, end: true),
            ],
          ),
          ...rows.map(
            (row) => pw.TableRow(
              children: [
                summaryCell(row.$1),
                summaryCell(
                  chargeSectionTotal(row.$2).toFinancial(isMoney: true),
                  end: true,
                ),
                summaryCell(
                  chargeSectionPaid(row.$2).toFinancial(isMoney: true),
                  end: true,
                ),
              ],
            ),
          ),
          pw.TableRow(
            decoration: pw.BoxDecoration(color: PdfColor.fromHex('#EEF2FF')),
            children: [
              summaryCell('Total', bold: true),
              summaryCell(
                total.toFinancial(isMoney: true),
                bold: true,
                end: true,
              ),
              summaryCell(
                totalPaid.toFinancial(isMoney: true),
                bold: true,
                end: true,
              ),
            ],
          ),
        ],
      ),
    ];
  }

  doc.addPage(
    pw.MultiPage(
      pageFormat: format,
      maxPages: 200,
      margin: const pw.EdgeInsets.fromLTRB(26, 24, 26, 28),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
          style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: 58,
                height: 58,
                padding: const pw.EdgeInsets.all(2),
                child: pw.Image(logo, fit: pw.BoxFit.contain),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'INPATIENT BILL INVOICE',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#0F172A'),
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      itemized
                          ? 'Detailed charges and payment summary'
                          : 'Category totals and amount paid',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FAFC'),
                  border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    kv('Patient Name', displayPatientName, strong: true),
                    kv('Patient ID', patientDisplayId, strong: true),
                    kv('Invoice ID', invoiceDisplayId),
                    if (admissionDateLabel != null &&
                        admissionDateLabel.trim().isNotEmpty)
                      kv('Admitted', admissionDateLabel.trim()),
                    if (dischargeDateLabel != null &&
                        dischargeDateLabel.trim().isNotEmpty)
                      kv('Discharged', dischargeDateLabel.trim()),
                    kv('Generated', _formatPdfDate(generatedAt)),
                  ],
                ),
              ),
            ),
            pw.SizedBox(width: 10),
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FAFC'),
                  border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    kv(
                      'Total Charges',
                      totalCharges.toFinancial(isMoney: true),
                      strong: true,
                    ),
                    kv(
                      'Total Paid',
                      (totalPayments + walletBalance).toFinancial(
                        isMoney: true,
                      ),
                      strong: true,
                    ),
                    kv(
                      'Currently Owing',
                      ((balanceDue - walletBalance) > 0
                              ? (balanceDue - walletBalance)
                              : 0.0)
                          .toFinancial(isMoney: true),
                      strong: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (wardStayLines.isNotEmpty) ...[
          pw.SizedBox(height: 10),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F8FAFC'),
              border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Ward stays',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                for (final line in wardStayLines)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 3),
                    child: pw.Text(
                      line,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ),
              ],
            ),
          ),
        ],
        pw.SizedBox(height: 14),
        if (itemized)
          for (final row in categorySections) ...section(row.$1, row.$2)
        else
          ...summaryTable(),
      ],
    ),
  );
  return doc.save();
}
