import 'package:helty/src/printing/pdf/org_pdf_logo.dart';
import 'package:helty/src/helper/date.formatter.dart';
import 'package:helty/src/lab/models/lab_models.dart';
import 'package:helty/src/lab/utils/lab_ast_display.dart';
import 'package:helty/src/lab/utils/lab_reference_evaluation.dart';
import 'package:helty/src/printing/pdf/report_template_preference.dart';
import 'package:helty/src/printing/pdf/report_templates/report_pdf_theme.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class _PdfStatusColors {
  const _PdfStatusColors({
    required this.background,
    required this.border,
    required this.foreground,
  });

  final PdfColor background;
  final PdfColor border;
  final PdfColor foreground;
}

pw.Widget _labStatusPill(LabOrderStatus status) {
  final style = _labPdfStatusStyle(status);
  return pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: pw.BoxDecoration(
      color: style.background,
      borderRadius: pw.BorderRadius.circular(20),
      border: pw.Border.all(color: style.border, width: 0.5),
    ),
    child: pw.Text(
      _labStatusLabel(status).toUpperCase(),
      style: pw.TextStyle(
        fontSize: 7.5,
        fontWeight: pw.FontWeight.bold,
        color: style.foreground,
        letterSpacing: 0.6,
      ),
    ),
  );
}

// Legacy palette chrome lives in ReportPdfTheme implementations.
typedef _LabPdfPalette = ReportPdfTheme;

extension on ReportPdfTheme {
  pw.Widget hospitalHeader(pw.ImageProvider logoImage) => header(
    logo: logoImage,
    subtitle: 'Clinical laboratory · Quality-assured diagnostics',
  );

  pw.Widget labReportBanner() => reportBanner('Laboratory Report');

  pw.Widget statusPill(LabOrderStatus status) => _labStatusPill(status);
}

/// Whether a single result line should appear on a printed report.
bool _labResultIsPrintable(LabResult r) =>
    !r.hiddenFromReport && r.value.trim().isNotEmpty;

/// Whether an order item has results visible on a patient report.
bool labOrderItemHasPrintableResults(LabOrderItem item) =>
    item.results.any(_labResultIsPrintable);

PdfColor _astResultPdfColor(LabAstResultOption option) {
  return switch (classifyLabAstResult(option)) {
    LabAstInterpretation.sensitive => PdfColor.fromHex('#166534'),
    LabAstInterpretation.resistant => PdfColor.fromHex('#B91C1C'),
    LabAstInterpretation.intermediate => PdfColor.fromHex('#B45309'),
    LabAstInterpretation.other => PdfColors.grey900,
  };
}

pw.Widget _labBuildTestHeaderWidget(
  _LabPdfPalette palette, {
  required int index,
  required String testName,
  required String? orderShortId,
  required String sampleType,
  required bool hasSample,
}) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 6),
    decoration: pw.BoxDecoration(
      color: palette.surface,
      borderRadius: pw.BorderRadius.circular(12),
      border: pw.Border.all(color: palette.border, width: 0.65),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: pw.BoxDecoration(
            color: palette.surface,
            borderRadius: const pw.BorderRadius.vertical(
              top: pw.Radius.circular(11),
            ),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: 28,
                height: 28,
                alignment: pw.Alignment.center,
                decoration: pw.BoxDecoration(
                  color: palette.primary,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  index.toString().padLeft(2, '0'),
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      testName,
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: palette.primary,
                      ),
                    ),
                    if (orderShortId != null)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 2),
                        child: pw.Text(
                          'Order #$orderShortId',
                          style: pw.TextStyle(
                            fontSize: 8,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    if (sampleType.isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 4),
                        child: pw.Row(
                          children: [
                            pw.Container(
                              padding: const pw.EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: pw.BoxDecoration(
                                color: palette.surfaceCard,
                                borderRadius: pw.BorderRadius.circular(6),
                                border: pw.Border.all(
                                  color: palette.border,
                                  width: 0.4,
                                ),
                              ),
                              child: pw.Text(
                                sampleType,
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  color: palette.textMuted,
                                ),
                              ),
                            ),
                            if (hasSample) ...[
                              pw.SizedBox(width: 8),
                              pw.Container(
                                padding: const pw.EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: pw.BoxDecoration(
                                  color: PdfColor.fromHex('#DCFCE7'),
                                  borderRadius: pw.BorderRadius.circular(6),
                                  border: pw.Border.all(
                                    color: PdfColor.fromHex('#86EFAC'),
                                    width: 0.4,
                                  ),
                                ),
                                child: pw.Text(
                                  'SAMPLE COLLECTED',
                                  style: pw.TextStyle(
                                    fontSize: 7.5,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColor.fromHex('#166534'),
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        pw.Container(height: 0.5, color: palette.border),
      ],
    ),
  );
}

pw.Widget _labBuildEmptyResultsWidget(
  _LabPdfPalette palette,
  LabOrderItem item,
) {
  return pw.Container(
    width: double.infinity,
    margin: const pw.EdgeInsets.only(bottom: 8),
    padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    decoration: pw.BoxDecoration(
      color: palette.surface,
      borderRadius: pw.BorderRadius.circular(10),
      border: pw.Border.all(color: palette.border, width: 0.5),
    ),
    child: pw.Row(
      children: [
        pw.Container(
          width: 3,
          height: 36,
          decoration: pw.BoxDecoration(
            color: PdfColor.fromInt(0xB3D4AF37),
            borderRadius: pw.BorderRadius.circular(2),
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: pw.Text(
            item.results.isEmpty
                ? 'No results have been entered for this test yet.'
                : item.results.every((r) => r.hiddenFromReport)
                ? 'All result lines are hidden from the patient report.'
                : 'No result values are available for this report.',
            style: pw.TextStyle(
              fontSize: 9,
              color: palette.textMuted,
              lineSpacing: 1.25,
            ),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _labBuildResultsTableWidget(
  _LabPdfPalette palette, {
  required List<LabResult> reportResults,
  required Map<String, LabTestField> fieldMap,
}) {
  return pw.Table(
    border: pw.TableBorder(
      horizontalInside: pw.BorderSide(color: palette.border, width: 0.4),
      verticalInside: pw.BorderSide(color: palette.border, width: 0.35),
      left: pw.BorderSide(color: palette.border, width: 0.5),
      right: pw.BorderSide(color: palette.border, width: 0.5),
      top: pw.BorderSide(color: palette.border, width: 0.5),
      bottom: pw.BorderSide(color: palette.border, width: 0.5),
    ),
    columnWidths: const {
      0: pw.FlexColumnWidth(3),
      1: pw.FlexColumnWidth(2.2),
      2: pw.FlexColumnWidth(1.8),
      3: pw.FlexColumnWidth(2.2),
    },
    children: [
      pw.TableRow(
        decoration: pw.BoxDecoration(color: palette.primary),
        children: [
          _labBuildTableHeaderCell('Parameter', light: true),
          _labBuildTableHeaderCell('Result', light: true),
          _labBuildTableHeaderCell('Unit', light: true),
          _labBuildTableHeaderCell('Reference', light: true),
        ],
      ),
      ...reportResults.asMap().entries.map((e) {
        final rowIndex = e.key;
        final r = e.value;
        final field = r.field ?? fieldMap[r.fieldId];
        final eval = resolveLabReferenceEvaluation(
          value: r.value,
          referenceRange: field?.referenceRange,
          serverEvaluation: r.referenceEvaluation,
        );
        final embedded = parseEmbeddedAstReport(r.value);
        final resultText = embedded != null
            ? (embedded.narrative.isEmpty
                  ? 'See antibiotic susceptibility'
                  : embedded.narrative)
            : labPdfResultValueTextFor(r.value, eval);
        final resultColor =
            labPdfReferenceValueColor(
              eval,
              abnormalColor: PdfColor.fromHex('#DC2626'),
            ) ??
            palette.primary;
        final stripe = rowIndex.isEven ? PdfColors.white : palette.surface;
        return pw.TableRow(
          decoration: pw.BoxDecoration(color: stripe),
          children: [
            _labBuildTableCell(field?.label ?? r.fieldId),
            _labBuildTableCell(
              resultText,
              isBold: true,
              valueColor: resultColor,
            ),
            _labBuildTableCell(field?.unit ?? ''),
            _labBuildTableCell(field?.referenceRange ?? '', muted: true),
          ],
        );
      }),
    ],
  );
}

List<pw.Widget> _labBuildAstPdfWidgets(
  _LabPdfPalette palette,
  LabOrderItem item,
) {
  final results = sortedLabAstResults(item.astResults);
  final widgets = <pw.Widget>[
    pw.SizedBox(height: 12),
    pw.Text(
      'Antibiotic Susceptibility',
      style: pw.TextStyle(
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
        color: palette.primary,
      ),
    ),
    pw.SizedBox(height: 8),
  ];

  if (results.isEmpty) {
    widgets.add(
      pw.Text(
        'AST pending',
        style: pw.TextStyle(
          fontSize: 9,
          color: palette.textMuted,
          fontStyle: pw.FontStyle.italic,
        ),
      ),
    );
    return widgets;
  }

  final legend = labAstResultLegend(results);
  widgets.add(
    pw.Table(
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: palette.border, width: 0.4),
        verticalInside: pw.BorderSide(color: palette.border, width: 0.35),
        left: pw.BorderSide(color: palette.border, width: 0.5),
        right: pw.BorderSide(color: palette.border, width: 0.5),
        top: pw.BorderSide(color: palette.border, width: 0.5),
        bottom: pw.BorderSide(color: palette.border, width: 0.5),
      ),
      columnWidths: const {
        0: pw.FlexColumnWidth(4.2),
        1: pw.FlexColumnWidth(1.4),
        2: pw.FlexColumnWidth(2.8),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: palette.primary),
          children: [
            _labBuildTableHeaderCell('Antibiotic', light: true),
            _labBuildTableHeaderCell('Code', light: true),
            _labBuildTableHeaderCell('Result', light: true),
          ],
        ),
        ...results.asMap().entries.map((e) {
          final rowIndex = e.key;
          final result = e.value;
          final stripe = rowIndex.isEven ? PdfColors.white : palette.surface;
          return pw.TableRow(
            decoration: pw.BoxDecoration(color: stripe),
            children: [
              _labBuildTableCell(labAstAntibioticName(result.antibiotic)),
              _labBuildTableCell(
                labAstAntibioticCode(result.antibiotic),
                muted: true,
              ),
              _labBuildTableCell(
                labAstResultText(result.resultOption),
                isBold: true,
                valueColor: _astResultPdfColor(result.resultOption),
              ),
            ],
          );
        }),
      ],
    ),
  );
  if (legend != null) {
    widgets.add(
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 4),
        child: pw.Text(
          legend,
          style: pw.TextStyle(fontSize: 8, color: palette.textMuted),
        ),
      ),
    );
  }
  return widgets;
}

List<pw.Widget> _labEmbeddedAstSections(
  _LabPdfPalette palette,
  List<LabResult> results,
) {
  final widgets = <pw.Widget>[];
  for (final result in results) {
    final report = parseEmbeddedAstReport(result.value);
    if (report == null) continue;
    final legend = report.legend.isEmpty
        ? null
        : report.legend
              .map((item) => '${item.code} = ${item.meaning}')
              .join(' | ');
    widgets.add(pw.SizedBox(height: 10));
    widgets.add(
      pw.Text(
        'Antibiotic Susceptibility',
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: palette.primary,
        ),
      ),
    );
    widgets.add(pw.SizedBox(height: 6));
    widgets.add(
      pw.Table(
        border: pw.TableBorder(
          horizontalInside: pw.BorderSide(color: palette.border, width: 0.4),
          verticalInside: pw.BorderSide(color: palette.border, width: 0.35),
          left: pw.BorderSide(color: palette.border, width: 0.5),
          right: pw.BorderSide(color: palette.border, width: 0.5),
          top: pw.BorderSide(color: palette.border, width: 0.5),
          bottom: pw.BorderSide(color: palette.border, width: 0.5),
        ),
        columnWidths: const {
          0: pw.FlexColumnWidth(4.2),
          1: pw.FlexColumnWidth(1.6),
        },
        children: [
          pw.TableRow(
            decoration: pw.BoxDecoration(color: palette.primary),
            children: [
              _labBuildTableHeaderCell('Antibiotic', light: true),
              _labBuildTableHeaderCell('Result', light: true),
            ],
          ),
          ...report.rows.asMap().entries.map((entry) {
            final stripe = entry.key.isEven ? PdfColors.white : palette.surface;
            final row = entry.value;
            return pw.TableRow(
              decoration: pw.BoxDecoration(color: stripe),
              children: [
                _labBuildTableCell(row.antibiotic),
                _labBuildTableCell(
                  row.result,
                  isBold: true,
                  valueColor: switch (classifyAstToken(row.result)) {
                    LabAstInterpretation.sensitive => PdfColor.fromHex(
                      '#166534',
                    ),
                    LabAstInterpretation.resistant => PdfColor.fromHex(
                      '#B91C1C',
                    ),
                    LabAstInterpretation.intermediate => PdfColor.fromHex(
                      '#B45309',
                    ),
                    LabAstInterpretation.other => palette.primary,
                  },
                ),
              ],
            );
          }),
        ],
      ),
    );
    if (legend != null) {
      widgets.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4),
          child: pw.Text(
            legend,
            style: pw.TextStyle(fontSize: 8, color: palette.textMuted),
          ),
        ),
      );
    }
  }
  return widgets;
}

Future<pw.ImageProvider> _loadLabPdfLogo() => loadOrgPdfLogo();

String _labCollectionDateLabel(
  Iterable<
    ({
      LabOrderItem item,
      DateTime? sampleCollectedAt,
      DateTime? createdAt,
    })
  >
  sources,
) {
  final labels = <String>[];
  final seen = <String>{};
  for (final source in sources) {
    final instant =
        source.item.sample?.collectionTime ??
        source.sampleCollectedAt ??
        source.createdAt;
    if (instant == null) continue;
    final label = DateFormatter.dateTime24(instant);
    if (seen.add(label)) labels.add(label);
  }
  return labels.isEmpty ? '—' : labels.join(', ');
}

List<pw.Widget> _labPdfPatientRows(
  _LabPdfPalette palette,
  LabOrderPatient? patient, {
  required String reportDate,
  String? orderDate,
  String? collectionDate,
}) {
  final age = DateFormatter.patientAgeLabel(
    dob: patient?.dob,
    ageYears: patient?.ageYears,
  );
  return [
    palette.kv(
      'Full name',
      patient?.capitalizedDisplayName.isNotEmpty == true
          ? patient!.capitalizedDisplayName
          : 'N/A',
      emphasize: true,
    ),
    if (patient?.patientId?.trim().isNotEmpty == true)
      palette.kv('Patient ID', patient!.patientId!.trim()),
    if (patient?.gender?.trim().isNotEmpty == true)
      palette.kv('Gender', patient!.gender!.trim()),
    palette.kv('Age', age ?? '—'),
    if (collectionDate != null) palette.kv('Collection Date', collectionDate),
    if (orderDate != null) palette.kv('Order date', orderDate),
    palette.kv('Report date', reportDate),
  ];
}

/// Builds PDF sections for one or more order items.
List<pw.Widget> _buildLabOrderItemPdfSections(
  _LabPdfPalette palette, {
  required List<({LabOrderItem item, int index, String? orderShortId})> entries,
}) {
  return entries.expand((entry) {
    final index = entry.index;
    final item = entry.item;
    final orderShortId = entry.orderShortId;
    final testName = item.testVersion?.test?.name ?? 'Test';
    final sampleType = item.testVersion?.test?.sampleType ?? '';
    final hasSample = item.sample != null;
    final fields = item.fields ?? item.testVersion?.fields ?? [];
    final fieldMap = {for (final f in fields) f.id: f};
    final reportResults = item.results.where(_labResultIsPrintable).toList();

    final widgets = <pw.Widget>[
      _labBuildTestHeaderWidget(
        palette,
        index: index,
        testName: testName,
        orderShortId: orderShortId,
        sampleType: sampleType,
        hasSample: hasSample,
      ),
    ];

    if (reportResults.isEmpty) {
      widgets.add(_labBuildEmptyResultsWidget(palette, item));
    } else {
      widgets.add(
        _labBuildResultsTableWidget(
          palette,
          reportResults: reportResults,
          fieldMap: fieldMap,
        ),
      );
    }

    final hasEmbedded = reportResults.any(
      (result) => parseEmbeddedAstReport(result.value) != null,
    );
    if (item.astRequested && (item.astResults.isNotEmpty || !hasEmbedded)) {
      widgets.addAll(_labBuildAstPdfWidgets(palette, item));
    }
    widgets.addAll(_labEmbeddedAstSections(palette, reportResults));

    final notes = item.scientistNotes?.trim() ?? '';
    if (notes.isNotEmpty) {
      widgets.add(_labBuildScientistNotes(palette, notes));
    }

    widgets.add(pw.SizedBox(height: 14));
    return widgets;
  }).toList();
}

pw.Widget _labBuildScientistNotes(_LabPdfPalette palette, String notes) {
  return pw.Container(
    width: double.infinity,
    margin: const pw.EdgeInsets.only(top: 8),
    padding: const pw.EdgeInsets.fromLTRB(12, 8, 12, 10),
    decoration: pw.BoxDecoration(
      color: palette.surface,
      borderRadius: pw.BorderRadius.circular(8),
      border: pw.Border.all(color: palette.border, width: 0.6),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'SCIENTIST NOTES',
          style: pw.TextStyle(
            fontSize: 7.5,
            fontWeight: pw.FontWeight.bold,
            color: palette.primary,
            letterSpacing: 0.5,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          notes,
          style: pw.TextStyle(
            fontSize: 9,
            color: PdfColors.grey900,
            lineSpacing: 1.25,
          ),
        ),
      ],
    ),
  );
}

/// Builds a laboratory order PDF for print / share.
Future<List<int>> buildLabOrderPdf(LabOrder order, PdfPageFormat format) async {
  final logoImage = await _loadLabPdfLogo();
  final palette = await resolveSelectedReportPdfTheme();

  final generatedOn = DateTime.now();
  final generatedStr = generatedOn.toIso8601String().split('T').first;
  final orderDateStr = order.createdAt != null
      ? order.createdAt!.toIso8601String().split('T').first
      : '—';

  final itemEntries = order.items
      .asMap()
      .entries
      .map(
        (e) => (item: e.value, index: e.key + 1, orderShortId: null as String?),
      )
      .toList();

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: format,
      maxPages: 200,
      margin: const pw.EdgeInsets.fromLTRB(38, 34, 38, 40),
      header: (context) {
        if (context.pageNumber == 1) return pw.SizedBox();
        return palette.continuationHeader(
          'Laboratory report · #${_labOrderShortId(order.id)}',
        );
      },
      footer: (context) => palette.pageFooter(generatedStr, context),
      build: (context) {
        return [
          palette.hospitalHeader(logoImage),
          pw.SizedBox(height: 20),
          palette.labReportBanner(),
          pw.SizedBox(height: 18),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              palette.infoCard(
                title: 'PATIENT',
                rows: _labPdfPatientRows(
                  palette,
                  order.patient,
                  reportDate: generatedStr,
                  orderDate: orderDateStr,
                  collectionDate: _labCollectionDateLabel([
                    for (final item in order.items)
                      (
                        item: item,
                        sampleCollectedAt: order.sampleCollectedAt,
                        createdAt: order.createdAt,
                      ),
                  ]),
                ),
              ),
              pw.SizedBox(width: 14),
              palette.infoCard(
                title: 'ORDER',
                rows: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'Status',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            color: palette.textMuted,
                          ),
                        ),
                        pw.SizedBox(width: 10),
                        palette.statusPill(order.status),
                      ],
                    ),
                  ),
                  palette.kv(
                    'Order no.',
                    '#${_labOrderShortId(order.id)}',
                    emphasize: true,
                  ),
                  if (order.printDoctorName.isNotEmpty)
                    palette.kv('Doctor', order.printDoctorName),
                  palette.kv(
                    'Items',
                    '${order.items.length} test${order.items.length == 1 ? '' : 's'}',
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 22),
          palette.resultsSummaryHeader(),
          pw.SizedBox(height: 12),
          ..._buildLabOrderItemPdfSections(palette, entries: itemEntries),
          palette.signatureSection(),
        ];
      },
    ),
  );
  return doc.save();
}

/// Combined PDF for selected tests from one patient (may span multiple orders).
Future<List<int>> buildLabPatientItemsPdf({
  required LabOrderPatient patient,
  required List<({LabOrder order, LabOrderItem item})> entries,
  required PdfPageFormat format,
}) async {
  final printable = entries
      .where((e) => labOrderItemHasPrintableResults(e.item))
      .toList();
  if (printable.isEmpty) return [];

  final logoImage = await _loadLabPdfLogo();
  final palette = await resolveSelectedReportPdfTheme();

  final generatedOn = DateTime.now();
  final generatedStr = generatedOn.toIso8601String().split('T').first;

  final orderIds = printable.map((e) => e.order.id).toSet();
  final showOrderRef = orderIds.length > 1;
  final orderSummary = orderIds
      .map((id) => '#${_labOrderShortId(id)}')
      .join(', ');

  final itemEntries = printable
      .asMap()
      .entries
      .map(
        (e) => (
          item: e.value.item,
          index: e.key + 1,
          orderShortId: showOrderRef
              ? _labOrderShortId(e.value.order.id)
              : null as String?,
        ),
      )
      .toList();

  final doctorName = LabOrder.combinedPrintDoctorName(
    printable.map((entry) => entry.order),
  );

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: format,
      maxPages: 200,
      margin: const pw.EdgeInsets.fromLTRB(38, 34, 38, 40),
      header: (context) {
        if (context.pageNumber == 1) return pw.SizedBox();
        return palette.continuationHeader(
          'Laboratory report · ${patient.capitalizedDisplayName.isNotEmpty ? patient.capitalizedDisplayName : patient.displayName}',
        );
      },
      footer: (context) => palette.pageFooter(generatedStr, context),
      build: (context) {
        return [
          palette.hospitalHeader(logoImage),
          pw.SizedBox(height: 20),
          palette.labReportBanner(),
          pw.SizedBox(height: 18),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              palette.infoCard(
                title: 'PATIENT',
                rows: _labPdfPatientRows(
                  palette,
                  patient,
                  reportDate: generatedStr,
                  collectionDate: _labCollectionDateLabel([
                    for (final entry in printable)
                      (
                        item: entry.item,
                        sampleCollectedAt: entry.order.sampleCollectedAt,
                        createdAt: entry.order.createdAt,
                      ),
                  ]),
                ),
              ),
              pw.SizedBox(width: 14),
              palette.infoCard(
                title: 'ORDERS',
                rows: [
                  palette.kv('Order no.', orderSummary, emphasize: true),
                  if (doctorName.isNotEmpty) palette.kv('Doctor', doctorName),
                  palette.kv(
                    'Tests',
                    '${printable.length} test${printable.length == 1 ? '' : 's'}',
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 22),
          palette.resultsSummaryHeader(),
          pw.SizedBox(height: 12),
          ..._buildLabOrderItemPdfSections(palette, entries: itemEntries),
          palette.signatureSection(),
        ];
      },
    ),
  );
  return doc.save();
}

_PdfStatusColors _labPdfStatusStyle(LabOrderStatus status) {
  switch (status) {
    case LabOrderStatus.pending:
      return _PdfStatusColors(
        background: PdfColor.fromHex('#FEF9C3'),
        border: PdfColor.fromHex('#EAB308'),
        foreground: PdfColor.fromHex('#854D0E'),
      );
    case LabOrderStatus.sampleCollected:
      return _PdfStatusColors(
        background: PdfColor.fromHex('#E0F2FE'),
        border: PdfColor.fromHex('#38BDF8'),
        foreground: PdfColor.fromHex('#075985'),
      );
    case LabOrderStatus.processing:
      return _PdfStatusColors(
        background: PdfColor.fromHex('#FFEDD5'),
        border: PdfColor.fromHex('#FB923C'),
        foreground: PdfColor.fromHex('#9A3412'),
      );
    case LabOrderStatus.completed:
      return _PdfStatusColors(
        background: PdfColor.fromHex('#DCFCE7'),
        border: PdfColor.fromHex('#4ADE80'),
        foreground: PdfColor.fromHex('#166534'),
      );
    case LabOrderStatus.verified:
      return _PdfStatusColors(
        background: PdfColor.fromHex('#EDE9FE'),
        border: PdfColor.fromHex('#A78BFA'),
        foreground: PdfColor.fromHex('#5B21B6'),
      );
  }
}

String _labOrderShortId(String id) => id.length > 8 ? id.substring(0, 8) : id;

pw.Widget _labBuildTableHeaderCell(String text, {bool light = false}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 8),
    child: pw.Text(
      text.toUpperCase(),
      style: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        fontSize: 8.5,
        letterSpacing: 0.6,
        color: light ? PdfColors.white : PdfColors.grey900,
      ),
    ),
  );
}

pw.Widget _labBuildTableCell(
  String text, {
  bool isBold = false,
  PdfColor? valueColor,
  bool muted = false,
}) {
  final color =
      valueColor ?? (muted ? PdfColor.fromHex('#64748B') : PdfColors.grey900);
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 7, horizontal: 8),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: color,
      ),
    ),
  );
}

String _labStatusLabel(LabOrderStatus s) {
  switch (s) {
    case LabOrderStatus.pending:
      return 'Pending';
    case LabOrderStatus.sampleCollected:
      return 'Sample collected';
    case LabOrderStatus.processing:
      return 'Processing';
    case LabOrderStatus.completed:
      return 'Completed';
    case LabOrderStatus.verified:
      return 'Verified';
  }
}
