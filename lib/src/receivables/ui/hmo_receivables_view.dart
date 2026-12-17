import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:helty/src/auth/billing_permissions.dart';
import 'package:helty/src/core/extensions/number.extention.dart';
import 'package:helty/src/core/responsive.dart';
import 'package:helty/src/core/widgets/search_field_busy_suffix.dart';
import 'package:helty/src/doctor/walk_in/walk_in_queue_metrics.dart';
import 'package:helty/src/helper/app_timezone.dart';
import 'package:helty/src/helper/date.formatter.dart';
import 'package:helty/src/helper/theme.dart';
import 'package:helty/src/models/hmo_models.dart';
import 'package:helty/src/models/receivables_models.dart';
import 'package:helty/src/motion/motion.dart';
import 'package:helty/src/providers/auth_provider.dart';
import 'package:helty/src/receivables/ui/receivables_analytics_screen.dart';
import 'package:helty/src/services/hmo_service.dart';
import 'package:helty/src/services/receivables_service.dart';
import 'package:helty/src/widgets/date.filter.dart';
import 'package:helty/src/widgets/helty_surface.dart';

const _iconBlue = Color(0xFF2563EB);
const _iconTeal = Color(0xFF0D9488);
const _iconPurple = Color(0xFF7C3AED);
const _iconPink = Color(0xFFDB2777);
const _iconIndigo = Color(0xFF4F46E5);
const _iconGreen = Color(0xFF16A34A);
const _iconAmber = Color(0xFFEA580C);

/// HMO coverage for a date range, laid out like Walk-in Queue.
class HmoReceivablesView extends ConsumerStatefulWidget {
  const HmoReceivablesView({super.key});

  @override
  ConsumerState<HmoReceivablesView> createState() => _HmoReceivablesViewState();
}

class _HmoReceivablesViewState extends ConsumerState<HmoReceivablesView> {
  final _service = ReceivablesService();
  final _hmoService = HmoService();
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  bool _loading = true;
  String? _error;
  List<ReceivableItem> _items = const [];
  List<HmoListItem> _hmoOptions = const [];
  String? _selectedHmoId;
  String _statusValue = 'all';
  String _searchQuery = '';
  late DateTime _fromDate;
  late DateTime _toDate;
  static const _pageSize = 20;
  int _skip = 0;

  @override
  void initState() {
    super.initState();
    final now = AppTimezone.now();
    _fromDate = AppTimezone.startOfDay(now.subtract(const Duration(days: 6)));
    _toDate = AppTimezone.endOfDay(now);
    _searchCtrl.addListener(_onSearchChanged);
    _loadHmoOptions();
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final q = _searchCtrl.text.trim();
    if (q == _searchQuery) return;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _searchQuery = q;
      _load(reset: true);
    });
  }

  Future<void> _loadHmoOptions() async {
    try {
      final result = await _hmoService.list(take: 100);
      if (!mounted) return;
      setState(() => _hmoOptions = result.items);
    } catch (_) {}
  }

  Future<void> _load({bool reset = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      if (reset) _skip = 0;
    });
    try {
      final data = await _service.getHmoReceivables(
        take: 100,
        from: AppTimezone.toUtc(_fromDate),
        to: AppTimezone.toUtc(_toDate),
        hmoId: _selectedHmoId,
        search: _searchQuery.isEmpty ? null : _searchQuery,
        status: _statusValue == 'all' ? null : _statusValue,
      );
      if (!mounted) return;
      setState(() {
        _items = data;
        if (_skip >= data.length) _skip = 0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<ReceivableItem> get _page {
    if (_items.isEmpty) return const [];
    final start = _skip >= _items.length ? 0 : _skip;
    final end = math.min(start + _pageSize, _items.length);
    if (start >= end) return const [];
    return _items.sublist(start, end);
  }

  double get _outstanding =>
      _items.fold<double>(0, (sum, e) => sum + e.outstandingAmount);

  double get _covered => _items.fold<double>(0, (sum, e) => sum + e.amount);

  int get _hmoCount => _items
      .map((e) => (e.payerName ?? e.payerId ?? '').trim())
      .where((e) => e.isNotEmpty)
      .toSet()
      .length;

  bool get _kpisReady => !_loading || _items.isNotEmpty;

  String _dashCount(int value) => _kpisReady ? '$value' : '—';

  String _dashMoney(double value) =>
      _kpisReady ? value.toFinancial(isMoney: true) : '—';

  void _goPrev() {
    final next = _skip - _pageSize;
    setState(() => _skip = next < 0 ? 0 : next);
  }

  void _goNext() {
    final next = _skip + _pageSize;
    if (next >= _items.length) return;
    setState(() => _skip = next);
  }

  Future<void> _openAnalytics() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ReceivablesAnalyticsScreen(),
      ),
    );
  }

  double _dialogWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return math.min(560, width - 32);
  }

  Future<void> _openInvoiceDetail(ReceivableItem item) async {
    final width = _dialogWidth(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Invoice ${item.invoiceHumanId ?? item.invoiceUuid ?? ''}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: SizedBox(
          width: width,
          child: _InvoiceDetailBody(item: item),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _recordRemittance() async {
    if (!canRecordRemittance(ref.read(authProvider).staff)) return;
    final items = _items;
    if (items.isEmpty) return;
    final selected = <String, bool>{
      for (final e in items.take(10)) e.coverageId: false,
    };
    final amountCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    final width = _dialogWidth(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final chosen = items
              .where((e) => selected[e.coverageId] == true)
              .toList();
          final autoTotal = chosen.fold<double>(
            0,
            (s, e) => s + e.outstandingAmount,
          );
          if (amountCtrl.text.trim().isEmpty && autoTotal > 0) {
            amountCtrl.text = autoTotal.toStringAsFixed(2);
          }
          return AlertDialog(
            title: const Text('Record remittance'),
            content: SizedBox(
              width: width,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...items.take(10).map(
                      (e) => CheckboxListTile(
                        title: HeltyEllipsisText(text: e.remittanceSummaryLine),
                        subtitle: Text(
                          '${e.outstandingAmount.toFinancial(isMoney: true)} · ${e.coverageId}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        value: selected[e.coverageId] ?? false,
                        onChanged: (v) => setDialog(() {
                          selected[e.coverageId] = v == true;
                          amountCtrl.text = items
                              .where((x) => selected[x.coverageId] == true)
                              .fold<double>(
                                0,
                                (s, x) => s + x.outstandingAmount,
                              )
                              .toStringAsFixed(2);
                        }),
                      ),
                    ),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Amount'),
                    ),
                    TextField(
                      controller: refCtrl,
                      decoration: const InputDecoration(labelText: 'Reference'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Submit'),
              ),
            ],
          );
        },
      ),
    );
    if (ok != true || !mounted) return;
    final chosen = items.where((e) => selected[e.coverageId] == true).toList();
    if (chosen.isEmpty) return;
    final total = double.tryParse(amountCtrl.text.trim()) ?? 0;
    final expected = chosen.fold<double>(0, (s, e) => s + e.outstandingAmount);
    if ((total - expected).abs() > 0.01) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Amount must equal selected line totals')),
      );
      return;
    }
    final hmoId = chosen.first.payerId;
    try {
      await _service.recordRemittance(
        RecordRemittancePayload(
          payerType: 'HMO',
          hmoId: hmoId == null || hmoId.isEmpty ? null : hmoId,
          amount: total,
          reference: refCtrl.text.trim(),
          lines: chosen
              .map(
                (e) => RemittanceLinePayload(
                  coverageId: e.coverageId,
                  amount: e.outstandingAmount,
                ),
              )
              .toList(),
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _openFilters({required bool compact}) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.18),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Dialog(
          alignment: Alignment.topRight,
          insetPadding: const EdgeInsets.fromLTRB(16, 72, 16, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: math.min(360, _dialogWidth(ctx))),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const HeltySolidIcon(
                        icon: Icons.tune,
                        color: _iconPurple,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Filters',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(ctx).maybePop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (compact) ...[
                              _hmoDropdown(ctx),
                              const SizedBox(height: 10),
                              _statusDropdown(ctx),
                              const SizedBox(height: 12),
                            ],
                            Text(
                              'Date range',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FromToDateFilter(
                              doRefresh: () => _load(reset: true),
                              dateFilter: true,
                              notifyOnInit: false,
                              initialFrom: _fromDate,
                              initialTo: _toDate,
                              onFilterChanged: (query, category, from, to) {
                                final nextFrom = from ?? _fromDate;
                                final nextTo = to ?? _toDate;
                                if (nextFrom == _fromDate && nextTo == _toDate) {
                                  return;
                                }
                                setState(() {
                                  _fromDate = nextFrom;
                                  _toDate = nextTo;
                                });
                                _load(reset: true);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color iconColor,
    String? hint,
  }) {
    final cs = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      prefixIcon: Padding(
        padding: const EdgeInsets.all(6),
        child: HeltySolidIcon(
          icon: icon,
          color: iconColor,
          size: 22,
          iconSize: 13,
          radius: 6,
        ),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      filled: true,
      fillColor: cs.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: cs.outline.withValues(alpha: 0.35)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: cs.outline.withValues(alpha: 0.35)),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      labelStyle: const TextStyle(fontSize: 11),
    );
  }

  Widget _searchField(BuildContext context) {
    return TextField(
      controller: _searchCtrl,
      style: const TextStyle(fontSize: 12),
      decoration: _fieldDecoration(
        context,
        label: 'Search',
        hint: 'Patient, invoice, or HMO',
        icon: Icons.search,
        iconColor: _iconIndigo,
      ).copyWith(
        suffixIcon: SearchFieldBusySuffix(
          busy: (_searchDebounce?.isActive ?? false) || _loading,
          hasText: _searchCtrl.text.isNotEmpty,
        ),
      ),
    );
  }

  Widget _hmoDropdown(BuildContext context) {
    return DropdownButtonFormField<String?>(
      key: ValueKey('hmo-${_selectedHmoId ?? 'all'}'),
      initialValue: _selectedHmoId,
      isExpanded: true,
      style: TextStyle(
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: _fieldDecoration(
        context,
        label: 'HMO',
        icon: Icons.health_and_safety_outlined,
        iconColor: _iconBlue,
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All HMOs', overflow: TextOverflow.ellipsis),
        ),
        ..._hmoOptions.map(
          (hmo) => DropdownMenuItem<String?>(
            value: hmo.id,
            child: Text(hmo.name, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() => _selectedHmoId = value);
        _load(reset: true);
      },
    );
  }

  Widget _statusDropdown(BuildContext context) {
    return DropdownButtonFormField<String>(
      key: ValueKey('status-$_statusValue'),
      initialValue: _statusValue,
      isExpanded: true,
      style: TextStyle(
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: _fieldDecoration(
        context,
        label: 'Status',
        icon: Icons.flag_outlined,
        iconColor: _iconAmber,
      ),
      items: const [
        DropdownMenuItem(value: 'all', child: Text('All statuses')),
        DropdownMenuItem(value: 'APPLIED', child: Text('Applied')),
        DropdownMenuItem(value: 'SETTLED', child: Text('Settled')),
        DropdownMenuItem(value: 'REVERSED', child: Text('Reversed')),
      ],
      onChanged: (value) {
        if (value == null) return;
        setState(() => _statusValue = value);
        _load(reset: true);
      },
    );
  }

  Widget _filterButton({required bool compact}) {
    return IconButton(
      tooltip: 'Filters',
      onPressed: () => _openFilters(compact: compact),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      icon: const HeltySolidIcon(
        icon: Icons.tune,
        color: _iconPurple,
        size: 32,
        iconSize: 16,
        radius: 8,
      ),
    );
  }

  Widget _filterBar({required bool compact}) {
    if (compact) {
      return Row(
        children: [
          Expanded(child: _searchField(context)),
          const SizedBox(width: 8),
          _filterButton(compact: true),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(flex: 3, child: _searchField(context)),
        const SizedBox(width: 8),
        Expanded(flex: 2, child: _hmoDropdown(context)),
        const SizedBox(width: 8),
        Expanded(flex: 2, child: _statusDropdown(context)),
        const SizedBox(width: 8),
        _filterButton(compact: false),
      ],
    );
  }

  Widget _header() {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final range =
        '${DateFormatter.shortDate(_fromDate)} – ${DateFormatter.shortDate(_toDate)}';
    final title = Row(
      children: [
        const HeltySolidIcon(
          icon: Icons.health_and_safety_outlined,
          color: _iconPurple,
          size: 34,
          iconSize: 18,
          radius: AppTheme.radiusMd,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HMO Receivables',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
              HeltyEllipsisText(
                text: 'Coverage recorded $range',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return title;
  }

  Widget _kpis({required bool snap}) {
    final items = [
      _Kpi(
        label: 'Records',
        value: _dashCount(_items.length),
        caption: 'In this date range',
        icon: Icons.receipt_long_outlined,
        accent: _iconBlue,
      ),
      _Kpi(
        label: 'Outstanding',
        value: _dashMoney(_outstanding),
        caption: 'Still owed by HMOs',
        icon: Icons.account_balance_wallet_outlined,
        accent: _iconAmber,
      ),
      _Kpi(
        label: 'Covered',
        value: _dashMoney(_covered),
        caption: 'Coverage amount',
        icon: Icons.savings_outlined,
        accent: _iconTeal,
      ),
      _Kpi(
        label: 'HMOs',
        value: _dashCount(_hmoCount),
        caption: 'Plans in this list',
        icon: Icons.groups_outlined,
        accent: _iconPink,
      ),
    ];
    if (snap) {
      return SizedBox(
        height: 78,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) =>
              SizedBox(width: 200, child: _KpiCard(item: items[i])),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
          return Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _KpiCard(item: items[i])),
              ],
            ],
          );
        }
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            mainAxisExtent: 72,
          ),
          itemBuilder: (context, i) => _KpiCard(item: items[i]),
        );
      },
    );
  }

  Widget _tableOrCards({required bool useCards}) {
    final page = _page;
    final footer = _PageFooter(
      skip: _skip,
      pageSize: _pageSize,
      shown: page.length,
      total: _items.length,
      hasMore: _skip + page.length < _items.length,
      onPrev: _goPrev,
      onNext: _goNext,
    );
    final body = _loading
        ? const HeltySkeleton.rows()
        : _error != null
        ? _Message(text: _error!, onRetry: () => _load())
        : page.isEmpty
        ? const _Message(text: 'No coverage in this date range.')
        : useCards
        ? ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            itemCount: page.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) => _CoverageCard(
              item: page[index],
              onView: () => _openInvoiceDetail(page[index]),
            ),
          )
        : _CoverageTable(
            items: page,
            skip: _skip,
            onView: _openInvoiceDetail,
          );

    return HeltySurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Expanded(child: body),
          footer,
        ],
      ),
    );
  }

  Widget _rail({required bool fill}) {
    final canRemit = canRecordRemittance(ref.watch(authProvider).staff);
    final counts = <String, int>{};
    for (final item in _items) {
      final key = (item.status ?? '—').trim();
      final label = key.isEmpty ? '—' : key;
      counts[label] = (counts[label] ?? 0) + 1;
    }
    final rows = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final actions = HeltySurfaceCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              HeltySolidIcon(
                icon: Icons.flash_on,
                color: _iconAmber,
                size: 26,
                iconSize: 14,
                radius: 7,
              ),
              SizedBox(width: 8),
              Text(
                'Quick Actions',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _RailButton(
            icon: Icons.request_quote_outlined,
            color: _iconGreen,
            label: 'Record remittance',
            onPressed: !canRemit || _items.isEmpty ? null : _recordRemittance,
          ),
          _RailButton(
            icon: Icons.analytics_outlined,
            color: _iconIndigo,
            label: 'Analytics',
            onPressed: _openAnalytics,
          ),
          _RailButton(
            icon: Icons.refresh,
            color: _iconTeal,
            label: 'Refresh',
            onPressed: () => _load(),
          ),
        ],
      ),
    );

    final breakdown = HeltySurfaceCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              HeltySolidIcon(
                icon: Icons.pie_chart_outline,
                color: _iconBlue,
                size: 26,
                iconSize: 14,
                radius: 7,
              ),
              SizedBox(width: 8),
              Text(
                'By status',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            Text(
              'No coverage in this range.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: _StatusChip(status: row.key),
                    ),
                    const Spacer(),
                    Text(
                      '${row.value}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );

    if (!fill) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          actions,
          const SizedBox(height: 10),
          breakdown,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        actions,
        const SizedBox(height: 10),
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            child: SizedBox.expand(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        HeltySolidIcon(
                          icon: Icons.pie_chart_outline,
                          color: _iconBlue,
                          size: 26,
                          iconSize: 14,
                          radius: 7,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'By status',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: rows.isEmpty
                          ? Text(
                              'No coverage in this range.',
                              style: Theme.of(context).textTheme.bodySmall,
                            )
                          : ListView(
                              children: [
                                for (final row in rows)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      children: [
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 140,
                                          ),
                                          child: _StatusChip(status: row.key),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${row.value}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      body: ResponsiveBody(
        center: false,
        builder: (context, bp) {
          final width = bp.maxWidth > 0
              ? bp.maxWidth
              : MediaQuery.sizeOf(context).width;
          final compact = width < WalkInQueueMetrics.cardBreakpoint;
          final showRail = width >= WalkInQueueMetrics.sidebarBreakpoint;
          final snapKpis = width < 520;

          final main = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeltyEntrance(child: _header()),
              const SizedBox(height: 10),
              HeltyEntrance(index: 1, child: _kpis(snap: snapKpis)),
              const SizedBox(height: 10),
              HeltyEntrance(index: 2, child: _filterBar(compact: compact)),
              const SizedBox(height: 10),
              Expanded(child: _tableOrCards(useCards: compact)),
            ],
          );

          if (!showRail) return main;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 9, child: main),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: _rail(fill: true)),
            ],
          );
        },
      ),
    );
  }
}

class _Kpi {
  const _Kpi({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color accent;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.item});

  final _Kpi item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return HeltySurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          HeltySolidIcon(
            icon: item.icon,
            color: item.accent,
            size: 30,
            iconSize: 16,
            radius: 8,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HeltyEllipsisText(
                  text: item.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                HeltyEllipsisText(
                  text: item.value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                HeltyEllipsisText(
                  text: item.caption,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PageFooter extends StatelessWidget {
  const _PageFooter({
    required this.skip,
    required this.pageSize,
    required this.shown,
    required this.total,
    required this.hasMore,
    required this.onPrev,
    required this.onNext,
  });

  final int skip;
  final int pageSize;
  final int shown;
  final int total;
  final bool hasMore;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final start = shown == 0 ? 0 : skip + 1;
    final end = skip + shown;
    final page = shown == 0 ? 0 : (skip ~/ pageSize) + 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: HeltyEllipsisText(
              text: shown == 0
                  ? 'No coverage rows to display'
                  : 'Showing $start–$end of $total coverage rows',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Previous page',
            onPressed: skip > 0 ? onPrev : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$page',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next page',
            onPressed: hasMore ? onNext : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _CoverageTable extends StatefulWidget {
  const _CoverageTable({
    required this.items,
    required this.skip,
    required this.onView,
  });

  final List<ReceivableItem> items;
  final int skip;
  final ValueChanged<ReceivableItem> onView;

  @override
  State<_CoverageTable> createState() => _CoverageTableState();
}

class _CoverageTableState extends State<_CoverageTable> {
  static const _gap = 20.0;
  static const _minWidth = 980.0;
  final ScrollController _horizontal = ScrollController();

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    Widget head(String label, {int flex = 2, bool end = false}) {
      return Expanded(
        flex: flex,
        child: HeltyEllipsisText(
          text: label,
          align: end ? TextAlign.end : TextAlign.start,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: cs.onSurfaceVariant,
          ),
        ),
      );
    }

    final header = Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
      child: Row(
        children: [
          head('DATE', flex: 3),
          const SizedBox(width: _gap),
          head('PATIENT', flex: 4),
          const SizedBox(width: _gap),
          head('INVOICE', flex: 3),
          const SizedBox(width: _gap),
          head('HMO', flex: 3),
          const SizedBox(width: _gap),
          head('PERCENT', flex: 2),
          const SizedBox(width: _gap),
          head('COVERED', flex: 2, end: true),
          const SizedBox(width: _gap),
          head('OUTSTANDING', flex: 2, end: true),
          const SizedBox(width: _gap),
          head('STATUS', flex: 2),
          const SizedBox(width: _gap),
          head('ACTIONS', flex: 3, end: true),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(constraints.maxWidth, _minWidth);
        final sheet = SizedBox(
          width: width,
          height: constraints.maxHeight,
          child: Column(
            children: [
              header,
              Expanded(
                child: ListView.builder(
                  primary: false,
                  itemCount: widget.items.length,
                  itemBuilder: (context, index) {
                    final item = widget.items[index];
                    return Material(
                          color: index.isOdd
                              ? cs.onSurface.withValues(alpha: 0.035)
                              : Colors.transparent,
                          child: InkWell(
                            onTap: () => widget.onView(item),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  _cell(
                                    _dateLabel(item),
                                    flex: 3,
                                  ),
                                  const SizedBox(width: _gap),
                                  _cell(_patientLabel(item), flex: 4),
                                  const SizedBox(width: _gap),
                                  _cell(_invoiceLabel(item), flex: 3),
                                  const SizedBox(width: _gap),
                                  _cell(_hmoLabel(item), flex: 3),
                                  const SizedBox(width: _gap),
                                  _cell(item.coverageLabel ?? '—', flex: 2),
                                  const SizedBox(width: _gap),
                                  _cell(
                                    item.amount.toFinancial(isMoney: true),
                                    flex: 2,
                                    end: true,
                                  ),
                                  const SizedBox(width: _gap),
                                  _cell(
                                    item.outstandingAmount.toFinancial(
                                      isMoney: true,
                                    ),
                                    flex: 2,
                                    end: true,
                                  ),
                                  const SizedBox(width: _gap),
                                  Expanded(
                                    flex: 2,
                                    child: _StatusChip(status: item.status),
                                  ),
                                  const SizedBox(width: _gap),
                                  Expanded(
                                    flex: 3,
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: _RowActions(
                                        onView: () => widget.onView(item),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
        if (constraints.maxWidth >= _minWidth) return sheet;
        return Scrollbar(
          controller: _horizontal,
          thumbVisibility: true,
          notificationPredicate: (notification) =>
              notification.metrics.axis == Axis.horizontal,
          child: SingleChildScrollView(
            controller: _horizontal,
            primary: false,
            scrollDirection: Axis.horizontal,
            child: sheet,
          ),
        );
      },
    );
  }

  Widget _cell(String text, {required int flex, bool end = false}) {
    return Expanded(
      flex: flex,
      child: HeltyEllipsisText(
        text: text,
        align: end ? TextAlign.end : TextAlign.start,
      ),
    );
  }
}

class _CoverageCard extends StatelessWidget {
  const _CoverageCard({required this.item, required this.onView});

  final ReceivableItem item;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return HeltySurfaceCard(
      onTap: onView,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: HeltyEllipsisText(
                  text: _patientLabel(item),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: _StatusChip(status: item.status),
              ),
            ],
          ),
          const SizedBox(height: 4),
          HeltyEllipsisText(
            text:
                '${_invoiceLabel(item)} · ${_hmoLabel(item)} · ${_dateLabel(item)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: HeltyEllipsisText(
                  text:
                      'Covered ${item.amount.toFinancial(isMoney: true)} · Due ${item.outstandingAmount.toFinancial(isMoney: true)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _RowActions(onView: onView),
            ],
          ),
        ],
      ),
    );
  }
}

class _RowActions extends StatelessWidget {
  const _RowActions({required this.onView});

  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OutlinedButton(
            onPressed: onView,
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: const StadiumBorder(),
            ),
            child: const Text('View'),
          ),
          PopupMenuButton<String>(
            tooltip: 'More actions',
            onSelected: (value) {
              if (value == 'view') onView();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'view', child: Text('View invoice')),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String? status;

  @override
  Widget build(BuildContext context) {
    final raw = status?.trim() ?? '';
    final label = raw.isEmpty ? '—' : raw;
    final color = switch (label.toUpperCase()) {
      'APPLIED' => _iconBlue,
      'SETTLED' => _iconGreen,
      'REVERSED' => _iconAmber,
      _ => _iconIndigo,
    };
    return HeltyEllipsisChip(label: label, color: color);
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            HeltySolidIcon(icon: icon, color: color, size: 28, iconSize: 15),
            const SizedBox(width: 8),
            Expanded(
              child: HeltyEllipsisText(
                text: label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: onPressed == null
                      ? Theme.of(context).disabledColor
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

class _InvoiceDetailBody extends StatelessWidget {
  const _InvoiceDetailBody({required this.item});

  final ReceivableItem item;

  @override
  Widget build(BuildContext context) {
    final lines = item.invoiceLines;
    final created = item.displayCreatedAt;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _line('Invoice', _invoiceLabel(item)),
          if ((item.invoiceStatus ?? '').isNotEmpty)
            _line('Invoice status', item.invoiceStatus!),
          if (created != null)
            _line('Date', DateFormatter.dateTime(created.toLocal())),
          _line('Patient', _patientLabel(item)),
          _line('HMO', _hmoLabel(item)),
          if (item.coverageLabel != null) _line('Coverage', item.coverageLabel!),
          if ((item.status ?? '').isNotEmpty) _line('Status', item.status!),
          _line(
            'Outstanding',
            item.outstandingAmount.toFinancial(isMoney: true),
          ),
          const SizedBox(height: 10),
          const Text(
            'Invoice items',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (lines.isEmpty)
            const Text('No line items on this invoice.')
          else
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: HeltyEllipsisText(
                  text:
                      '${line.displayName} · ${line.quantity} × ${line.unitPrice.toFinancial(isMoney: true)} · ${line.lineTotal.toFinancial(isMoney: true)}',
                ),
              ),
        ],
      ),
    );
  }

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(child: HeltyEllipsisText(text: value)),
        ],
      ),
    );
  }
}

String _dateLabel(ReceivableItem item) {
  final created = item.displayCreatedAt;
  if (created == null) return '—';
  return DateFormatter.dateTime(created.toLocal());
}

String _patientLabel(ReceivableItem item) {
  final name = item.patientDisplayName?.trim() ?? '';
  final id = item.patientPublicId?.trim() ?? '';
  if (name.isEmpty && id.isEmpty) return '—';
  if (id.isEmpty) return name;
  if (name.isEmpty) return id;
  return '$name · $id';
}

String _invoiceLabel(ReceivableItem item) {
  final ref = item.invoiceHumanId ?? item.invoiceUuid ?? item.invoiceId;
  final text = ref?.trim() ?? '';
  return text.isEmpty ? '—' : text;
}

String _hmoLabel(ReceivableItem item) {
  final name = item.payerName?.trim() ?? '';
  if (name.isNotEmpty) return name;
  final policy = item.policyName?.trim() ?? '';
  if (policy.isNotEmpty) return policy;
  final kind = item.kind?.trim() ?? '';
  return kind.isEmpty ? '—' : kind;
}
