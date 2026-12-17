import 'dart:async';

import 'package:flutter/material.dart';
import 'package:helty/src/core/utils/request_debouncer.dart';
import 'package:helty/src/core/widgets/search_field_busy_suffix.dart';

import '../helper/date.formatter.dart';

/// When parent width is below this, filters stack vertically (phone / narrow).
const kPatientsFilterCompactBreakpoint = 680.0;

typedef PatientsFilterChanged =
    FutureOr<void> Function(
      String query,
      String category,
      DateTime? from,
      DateTime? to,
    );

class PatientsFilterWidget extends StatefulWidget {
  final List<Map<String, String>> searchCategories;
  final Function doRefresh;
  final bool dateFilter;
  final PatientsFilterChanged onFilterChanged;

  const PatientsFilterWidget({
    super.key,
    required this.searchCategories,
    required this.onFilterChanged,
    required this.doRefresh,
    required this.dateFilter,
  });

  @override
  State<PatientsFilterWidget> createState() => _PatientsFilterWidgetState();
}

class _PatientsFilterWidgetState extends State<PatientsFilterWidget> {
  final TextEditingController _searchController = TextEditingController();
  final RequestDebouncer _searchDebouncer = RequestDebouncer();
  final SearchRequestGate _searchGate = SearchRequestGate();
  String? _selectedCategory;
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _searchPending = false;
  bool _searchLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.searchCategories.first['name'];
    if (widget.dateFilter) {
      final now = DateTime.now();
      _fromDate = DateTime(now.year, now.month, now.day, 0, 0, 0);
      _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    } else {
      _fromDate = null;
      _toDate = null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifyParent();
    });
  }

  @override
  void dispose() {
    _searchDebouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchDebouncer.cancel();
    setState(() {
      _searchController.clear();
      _selectedCategory = widget.searchCategories.first['name'];
      _searchPending = false;
      if (widget.dateFilter) {
        final now = DateTime.now();
        _fromDate = DateTime(now.year, now.month, now.day, 0, 0, 0);
        _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
      } else {
        _fromDate = null;
        _toDate = null;
      }
    });
    _notifyParent();
  }

  void _onSearchChanged(String _) {
    setState(() => _searchPending = true);
    _searchDebouncer.schedule(() {
      if (!mounted) return;
      setState(() => _searchPending = false);
      _notifyParent();
    });
  }

  void _onSearchSubmitted(String _) {
    _searchDebouncer.flush(() {
      if (!mounted) return;
      setState(() => _searchPending = false);
      _notifyParent();
    });
  }

  void _clearSearch() {
    _searchDebouncer.cancel();
    if (_searchController.text.isEmpty) return;
    _searchController.clear();
    setState(() => _searchPending = false);
    _notifyParent();
  }

  Future<void> _notifyParent() async {
    final generation = _searchGate.next();
    if (mounted) setState(() => _searchLoading = true);
    try {
      await widget.onFilterChanged(
        _searchController.text,
        _selectedCategory!,
        widget.dateFilter ? _fromDate : null,
        widget.dateFilter ? _toDate : null,
      );
    } finally {
      if (mounted && _searchGate.isCurrent(generation)) {
        setState(() => _searchLoading = false);
      }
    }
  }

  Future<void> _pickFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fromDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _fromDate = picked;
        if (_toDate != null && _toDate!.isBefore(_fromDate!)) {
          _toDate = null;
        }
      });
      await _notifyParent();
    }
  }

  Future<void> _pickToDate() async {
    if (_fromDate == null) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate ?? _fromDate!,
      firstDate: _fromDate!,
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _toDate = picked);
      await _notifyParent();
    }
  }

  InputDecoration _fieldDecoration(ColorScheme scheme) {
    return InputDecoration(
      hintText: 'Search…',
      prefixIcon: const Icon(Icons.search, size: 22),
      suffixIcon: SearchFieldBusySuffix(
        busy: _searchPending || _searchLoading,
        hasText: _searchController.text.isNotEmpty,
        onClear: _clearSearch,
      ),
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
    );
  }

  InputDecoration _dropdownDecoration(ColorScheme scheme) {
    return InputDecoration(
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _searchField(ColorScheme scheme) {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      onSubmitted: _onSearchSubmitted,
      textInputAction: TextInputAction.search,
      decoration: _fieldDecoration(scheme),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outline.withValues(alpha: 0.12)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow =
              constraints.maxWidth < kPatientsFilterCompactBreakpoint;

          return Padding(
            padding: EdgeInsets.all(narrow ? 12 : 16),
            child: narrow
                ? _buildCompactLayout(context, scheme)
                : _buildWideLayout(context, scheme),
          );
        },
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context, ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: _searchField(scheme)),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: _dropdownDecoration(scheme),
                items: widget.searchCategories.map((cat) {
                  return DropdownMenuItem(
                    value: cat['name'],
                    child: Text(cat['value']!),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setState(() => _selectedCategory = val);
                  _notifyParent();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (widget.dateFilter)
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: _DateTile(
                        label: 'From',
                        date: _fromDate,
                        onTap: _pickFromDate,
                        compact: false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DateTile(
                        label: 'To',
                        date: _toDate,
                        isEnabled: _fromDate != null,
                        onTap: _pickToDate,
                        compact: false,
                      ),
                    ),
                  ],
                ),
              )
            else
              const Spacer(),
            TextButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reset'),
              style: TextButton.styleFrom(foregroundColor: scheme.error),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompactLayout(BuildContext context, ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _searchField(scheme),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          isExpanded: true,
          decoration: _dropdownDecoration(scheme),
          items: widget.searchCategories.map((cat) {
            return DropdownMenuItem(
              value: cat['name'],
              child: Text(cat['value']!),
            );
          }).toList(),
          onChanged: (val) {
            if (val == null) return;
            setState(() => _selectedCategory = val);
            _notifyParent();
          },
        ),
        if (widget.dateFilter) ...[
          const SizedBox(height: 10),
          _DateTile(
            label: 'From',
            date: _fromDate,
            onTap: _pickFromDate,
            compact: true,
          ),
          const SizedBox(height: 8),
          _DateTile(
            label: 'To',
            date: _toDate,
            isEnabled: _fromDate != null,
            onTap: _pickToDate,
            compact: true,
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _resetFilters,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Reset'),
            style: TextButton.styleFrom(foregroundColor: scheme.error),
          ),
        ),
      ],
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;
  final bool isEnabled;
  final bool compact;

  const _DateTile({
    required this.label,
    required this.date,
    required this.onTap,
    this.isEnabled = true,
    this.compact = false,
  });

  String _dateLabel(BuildContext context) {
    if (date == null) {
      return compact ? 'Tap to choose' : 'Select date';
    }
    if (compact) {
      return DateFormatter.shortDate(date!);
    }
    return DateFormatter.medicalDate(date!);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Opacity(
      opacity: isEnabled ? 1.0 : 0.45,
      child: Material(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: compact ? 16 : 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    date == null
                        ? '$label Select'
                        : '$label ${_dateLabel(context)}',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (compact)
                  Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant,
                    size: 18,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
