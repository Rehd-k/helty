import 'package:auto_route/auto_route.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:helty/app_router.gr.dart';
import 'package:helty/src/billings/wallet_deposit_models.dart';
import 'package:helty/src/core/extensions/number.extention.dart';
import 'package:helty/src/core/responsive.dart';
import 'package:helty/src/helper/date.formatter.dart';
import 'package:helty/src/paitients/patient_providers.dart';
import 'package:helty/src/services/invoice_service.dart';
import 'package:helty/src/shared/finance_status_colors.dart';
import 'package:helty/src/widgets/table/reusable_async_table.dart';

@RoutePage()
class CreditDepositsScreen extends ConsumerStatefulWidget {
  const CreditDepositsScreen({super.key});

  @override
  ConsumerState<CreditDepositsScreen> createState() =>
      _CreditDepositsScreenState();
}

class _CreditDepositsScreenState extends ConsumerState<CreditDepositsScreen> {
  final InvoiceService _invoiceService = InvoiceService();
  final TextEditingController _searchController = TextEditingController();

  static const int _fetchPageSize = 500;

  String _searchQuery = '';
  DateTime? _dateFrom;
  DateTime? _dateTo;
  bool _loading = false;
  String? _loadError;
  int _tableDataGeneration = 0;
  List<WalletDepositRow> _rows = const [];
  WalletDepositRow? _selected;
  double _collected = 0;
  double _used = 0;
  double _remaining = 0;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _loadDeposits();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDeposits() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final result = await _invoiceService.listWalletDeposits(
        q: _searchQuery.trim().isEmpty ? null : _searchQuery.trim(),
        fromDate: _dateFrom,
        toDate: _dateTo,
        skip: 0,
        take: _fetchPageSize,
      );
      if (!mounted) return;
      WalletDepositRow? selected = _selected;
      if (selected != null) {
        selected = result.deposits.cast<WalletDepositRow?>().firstWhere(
          (row) => row?.id == selected!.id,
          orElse: () => null,
        );
      }
      setState(() {
        _rows = result.deposits;
        _totalCount = result.total;
        _collected = result.collected;
        _used = result.used;
        _remaining = result.remaining;
        _selected = selected;
        _tableDataGeneration++;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
        _rows = const [];
        _selected = null;
      });
    }
  }

  Future<PagedData<WalletDepositRow>> _fetchRows(int start, int count) async {
    if (_rows.isEmpty && !_loading) {
      return PagedData(items: const [], totalCount: 0);
    }
    final end = (start + count).clamp(0, _rows.length);
    final startClamped = start.clamp(0, _rows.length);
    final items = startClamped < end
        ? _rows.sublist(startClamped, end)
        : <WalletDepositRow>[];
    return PagedData(items: items, totalCount: _totalCount);
  }

  Future<void> _pickDate({required bool from}) async {
    final now = DateTime.now();
    final initial = from ? (_dateFrom ?? now) : (_dateTo ?? _dateFrom ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _dateFrom = picked;
      } else {
        _dateTo = picked;
      }
    });
    await _loadDeposits();
  }

  Future<void> _openBillingAccount(WalletDepositRow row) async {
    final uuid = row.patientUuid.trim();
    if (uuid.isEmpty) return;
    try {
      final patient = await ref
          .read(patientServiceProvider)
          .getPatientById(uuid);
      if (!mounted) return;
      ref.read(patientProvider.notifier).selectPatient(patient);
      await context.router.push(const PatientBillingAccountRoute());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open billing account: $e')),
      );
    }
  }

  Future<void> _openInvoice(
    WalletDepositRow row,
    WalletDepositUsage usage,
  ) async {
    final invoiceId = usage.invoiceId?.trim();
    if (invoiceId == null || invoiceId.isEmpty) return;
    await context.router.push(
      PatientBillingRoute(invoiceId: invoiceId, patientName: row.patientName),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: ResponsiveBody(
        center: false,
        builder: (context, bp) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveToolbar(
              actions: [
                SizedBox(
                  width: bp.isMobile ? double.infinity : 420,
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search patient, chart number, or reference...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 20,
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                      filled: true,
                      fillColor: colorScheme.onSurface.withValues(alpha: 0.03),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    style: const TextStyle(fontSize: 14),
                    onSubmitted: (value) {
                      setState(() => _searchQuery = value);
                      _loadDeposits();
                    },
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickDate(from: true),
                  icon: const Icon(Icons.event, size: 18),
                  label: Text(
                    _dateFrom == null
                        ? 'From today'
                        : DateFormatter.shortDate(_dateFrom!),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickDate(from: false),
                  icon: const Icon(Icons.event_available, size: 18),
                  label: Text(
                    _dateTo == null
                        ? 'To today'
                        : DateFormatter.shortDate(_dateTo!),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _searchQuery = '';
                      _dateFrom = null;
                      _dateTo = null;
                    });
                    _loadDeposits();
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _SummaryCard(
                  label: 'Collected',
                  value: _collected.toFinancial(isMoney: true),
                ),
                _SummaryCard(
                  label: 'Used',
                  value: _used.toFinancial(isMoney: true),
                ),
                _SummaryCard(
                  label: 'Remaining balance',
                  value: _remaining.toFinancial(isMoney: true),
                  emphasize: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loadError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Material(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      _loadError!,
                      style: TextStyle(color: colorScheme.onErrorContainer),
                    ),
                  ),
                ),
              ),
            if (_loading && _rows.isEmpty)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else
              Expanded(
                child: ResponsiveRowColumn(
                  firstFlex: 2,
                  secondFlex: 1,
                  gap: bp.isMobile ? 12 : 24,
                  first: ResponsiveDataTable(
                    horizontalScroll: false,
                    child: ReusableAsyncTable<WalletDepositRow>(
                      key: ValueKey(
                        '$_searchQuery$_dateFrom$_dateTo$_tableDataGeneration',
                      ),
                      enableSelection: false,
                      columns: const [
                        DataColumn2(label: Text('Date & Time')),
                        DataColumn2(label: Text('Patient')),
                        DataColumn2(label: Text('Amount')),
                        DataColumn2(label: Text('Used')),
                        DataColumn2(label: Text('Remaining')),
                        DataColumn2(label: Text('Status')),
                        DataColumn2(label: Text('Collected By')),
                      ],
                      fetchData: _fetchRows,
                      idGetter: (row) => row.id,
                      onRowTap: (row) => setState(() => _selected = row),
                      rowBuilder: (row) => [
                        DataCell(
                          Text(
                            row.createdAt == null
                                ? '—'
                                : DateFormatter.dateTime(row.createdAt!),
                          ),
                        ),
                        DataCell(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                row.patientName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                (row.patientId ?? '').trim().isEmpty
                                    ? 'No ID'
                                    : row.patientId!,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        DataCell(Text(row.amount.toFinancial(isMoney: true))),
                        DataCell(
                          Text(row.usedAmount.toFinancial(isMoney: true)),
                        ),
                        DataCell(
                          Text(
                            row.remainingAmount.toFinancial(isMoney: true),
                            style: TextStyle(
                              fontWeight: row.hasRemainingBalance
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                              color: row.hasRemainingBalance
                                  ? FinanceStatusColors.success(colorScheme)
                                  : null,
                            ),
                          ),
                        ),
                        DataCell(Text(row.statusLabel)),
                        DataCell(Text(row.collectedByName ?? '—')),
                      ],
                    ),
                  ),
                  second: _CreditDetailPane(
                    row: _selected,
                    onOpenBillingAccount: _selected == null
                        ? null
                        : () => _openBillingAccount(_selected!),
                    onOpenInvoice: _selected == null
                        ? null
                        : (usage) => _openInvoice(_selected!, usage),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: emphasize
            ? scheme.primaryContainer.withValues(alpha: 0.45)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _CreditDetailPane extends StatelessWidget {
  const _CreditDetailPane({
    required this.row,
    required this.onOpenBillingAccount,
    required this.onOpenInvoice,
  });

  final WalletDepositRow? row;
  final VoidCallback? onOpenBillingAccount;
  final void Function(WalletDepositUsage usage)? onOpenInvoice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (row == null) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outline.withValues(alpha: 0.2)),
        ),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Select a deposit to see whether it is still in the wallet or which invoices used it.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final selected = row!;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outline.withValues(alpha: 0.2)),
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            selected.patientName,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            selected.createdAt == null
                ? 'Deposit'
                : DateFormatter.dateTime(selected.createdAt!),
          ),
          const SizedBox(height: 12),
          Text('Deposited: ${selected.amount.toFinancial(isMoney: true)}'),
          Text('Used: ${selected.usedAmount.toFinancial(isMoney: true)}'),
          const SizedBox(height: 8),
          if (selected.hasRemainingBalance)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Balance remaining: ${selected.remainingAmount.toFinancial(isMoney: true)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          else
            const Text('This deposit has been fully used.'),
          const SizedBox(height: 16),
          if (selected.isUsed) ...[
            Text(
              'Used for',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (selected.usages.isEmpty)
              const Text(
                'Wallet spending was recorded, but no invoice link is available.',
              )
            else
              ...selected.usages.map((usage) {
                final invoiceLabel =
                    (usage.invoiceNumber ?? '').trim().isNotEmpty
                    ? usage.invoiceNumber!
                    : (usage.invoiceId ?? usage.reference);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    usage.isInvoicePayment
                        ? 'Invoice $invoiceLabel'
                        : (usage.reference.isEmpty
                              ? 'Wallet debit'
                              : usage.reference),
                  ),
                  subtitle: Text(
                    [
                      usage.amount.toFinancial(isMoney: true),
                      if (usage.usedAt != null)
                        DateFormatter.dateTime(usage.usedAt!),
                    ].join(' · '),
                  ),
                  trailing: usage.isInvoicePayment
                      ? const Icon(Icons.open_in_new, size: 18)
                      : null,
                  onTap: usage.isInvoicePayment && onOpenInvoice != null
                      ? () => onOpenInvoice!(usage)
                      : null,
                );
              }),
          ] else
            const Text(
              'This credit has not been used. The remaining amount is still in the patient wallet.',
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onOpenBillingAccount,
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: const Text('Open billing account'),
          ),
        ],
      ),
    );
  }
}
