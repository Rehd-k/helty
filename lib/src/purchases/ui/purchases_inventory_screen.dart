import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:helty/src/accounts/auth/accounting_permissions.dart';
import 'package:helty/src/providers/auth_provider.dart';
import 'package:helty/src/helper/date.formatter.dart';
import 'package:helty/src/core/responsive.dart';

import '../../core/errors/app_exception.dart';
import '../../core/extensions/number.extention.dart';
import '../models/purchases_model.dart';
import '../services/purchases_service.dart';
import 'add_item_screen.dart';
import 'item_filters_panel.dart';

/// Filter pill type for status filtering.
enum FilterPillType { all, inStock, lowStock, expiringSoon }

@RoutePage()
class PurchasesInventoryScreen extends StatefulWidget {
  const PurchasesInventoryScreen({super.key});

  @override
  State<PurchasesInventoryScreen> createState() =>
      _PurchasesInventoryScreenState();
}

class _PurchasesInventoryScreenState extends State<PurchasesInventoryScreen> {
  final PurchasesApiService _drugService = PurchasesApiService();

  List<PurchaseItem> _drugs = [];
  bool _isLoading = true;
  String _errorMessage = '';

  // Pagination & Sorting State
  int _currentPage = 1;
  int _pageSize = 25;
  int _totalItems = 0;
  int? _sortColumnIndex;
  bool _isAscending = true;
  String? _sortBy;

  PurchaseItem? _selectedDrug;
  bool _isFiltersOpen = false;
  final TextEditingController _searchController = TextEditingController();
  FilterPillType _filterPill = FilterPillType.all;

  // Additional filters
  String? _manufacturerId;
  String? _supplierId;
  DateTime? _manufacturingDateFrom;
  DateTime? _manufacturingDateTo;
  DateTime? _expiryDateFrom;
  DateTime? _expiryDateTo;

  List<PurchasesManufacturer> _manufacturers = [];
  List<PurchasesSupplier> _suppliers = [];
  bool _filtersLoaded = false;
  final Map<String, List<ItemLocationQuantity>> _drugLocationQuantities = {};
  final Set<String> _loadingDrugLocationIds = {};
  final Map<String, String> _drugLocationErrors = {};

  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchData();
    _loadFilterOptions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFilterOptions() async {
    if (_filtersLoaded) return;
    try {
      final manu = await _drugService.getManufacturers(
        const PurchasesQueryParams(pageSize: 500),
      );
      final supp = await _drugService.getSuppliers(
        const PurchasesQueryParams(pageSize: 500),
      );
      if (mounted) {
        setState(() {
          _manufacturers = manu.items;
          _suppliers = supp.items;
          _filtersLoaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _filtersLoaded = true);
    }
  }

  SearchPurchaseItemParams _buildSearchParams() {
    final query = _searchController.text.trim();
    bool? inStock;
    bool? lowStock;
    bool? expiringSoon;
    switch (_filterPill) {
      case FilterPillType.inStock:
        inStock = true;
        break;
      case FilterPillType.lowStock:
        lowStock = true;
        break;
      case FilterPillType.expiringSoon:
        expiringSoon = true;
        break;
      case FilterPillType.all:
        break;
    }
    return SearchPurchaseItemParams(
      search: query.isEmpty ? null : query,
      itemName: query.isEmpty ? null : query,
      manufacturerId: _manufacturerId,
      supplierId: _supplierId,
      manufacturingDateFrom: _manufacturingDateFrom,
      manufacturingDateTo: _manufacturingDateTo,
      expiryDateFrom: _expiryDateFrom,
      expiryDateTo: _expiryDateTo,
      inStock: inStock,
      lowStock: lowStock,
      expiringSoon: expiringSoon,
      limit: _pageSize,
      page: _currentPage,
      pageSize: _pageSize,
      sortBy: _sortBy,
      sortOrder: _isAscending ? 'asc' : 'desc',
    );
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final response = await _drugService.searchItems(_buildSearchParams());

      setState(() {
        _drugs = response.items;
        _totalItems = response.total;
        if (_drugs.isNotEmpty && _selectedDrug == null) {
          _selectedDrug = _drugs.first;
        }
      });
      if (_selectedDrug?.id != null) {
        await _fetchDrugLocationQuantities(_selectedDrug!.id!);
      }
    } on AppException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onSort(int columnIndex, bool ascending, String sortKey) {
    setState(() {
      _sortColumnIndex = columnIndex;
      _isAscending = ascending;
      _sortBy = sortKey;
    });
    _fetchData();
  }

  void _onPageChanged(int newPage) {
    setState(() {
      _currentPage = newPage;
    });
    _fetchData();
  }

  Future<void> _fetchDrugLocationQuantities(String itemId) async {
    if (itemId.trim().isEmpty) return;
    if (_loadingDrugLocationIds.contains(itemId)) return;

    setState(() {
      _loadingDrugLocationIds.add(itemId);
      _drugLocationErrors.remove(itemId);
    });

    try {
      final locations = await _drugService.getItemLocationQuantities(itemId);
      if (!mounted) return;
      setState(() {
        _drugLocationQuantities[itemId] = locations;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _drugLocationErrors[itemId] = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _drugLocationErrors[itemId] = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingDrugLocationIds.remove(itemId);
        });
      }
    }
  }

  void _selectDrug(PurchaseItem item) {
    setState(() {
      _selectedDrug = item;
      if (_isFiltersOpen) _isFiltersOpen = false;
    });
    final id = item.id;
    if (id != null && id.isNotEmpty) {
      _fetchDrugLocationQuantities(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          ResponsiveBody(
            center: false,
            bottomPadding: 16,
            builder: (context, bp) => ResponsiveRowColumn(
              firstFlex: 7,
              secondFlex: 3,
              gap: bp.isMobile ? 16 : 24,
              first: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(theme),
                  const SizedBox(height: 24),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _isLoading
                                ? const Center(
                                    child: CircularProgressIndicator(),
                                  )
                                : _errorMessage.isNotEmpty
                                ? Center(
                                    child: Text(
                                      _errorMessage,
                                      style: TextStyle(
                                        color: theme.colorScheme.error,
                                      ),
                                    ),
                                  )
                                : _buildTable(theme),
                          ),
                          _buildPagination(theme),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              second: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    left: bp.isMobile
                        ? BorderSide.none
                        : BorderSide(
                            color: theme.dividerColor.withValues(alpha: 0.2),
                          ),
                  ),
                ),
                child: _selectedDrug == null
                    ? SizedBox(
                        height: bp.isMobile ? 240 : null,
                        child: const Center(
                          child: Text("Select a medicine to view details"),
                        ),
                      )
                    : _buildDetailsPanel(theme, _selectedDrug!),
              ),
            ),
          ),

          if (_isFiltersOpen)
            Positioned(
              top: 0,
              right: 0,
              bottom: 0,
              child: Material(
                color: theme.colorScheme.surfaceContainerHigh,
                child: Container(
                  width: 360,
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Filters',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: 'Close filters',
                              onPressed: () =>
                                  setState(() => _isFiltersOpen = false),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ItemFiltersPanel(
                          theme: theme,
                          searchController: _searchController,
                          onPerformSearch: () {
                            setState(() => _currentPage = 1);
                            _fetchData();
                          },
                          filterPill: _filterPill,
                          onFilterPillChanged: (pill) {
                            setState(() {
                              _filterPill = pill;
                              _currentPage = 1;
                            });
                            _fetchData();
                          },
                          manufacturers: _manufacturers,
                          suppliers: _suppliers,
                          selectedManufacturerId: _manufacturerId,
                          onManufacturerChanged: (v) {
                            setState(() {
                              _manufacturerId = v;
                              _currentPage = 1;
                            });
                            _fetchData();
                          },
                          selectedSupplierId: _supplierId,
                          onSupplierChanged: (v) {
                            setState(() {
                              _supplierId = v;
                              _currentPage = 1;
                            });
                            _fetchData();
                          },
                          manufacturingDateFrom: _manufacturingDateFrom,
                          manufacturingDateTo: _manufacturingDateTo,
                          onManufacturingDateFromChanged: (d) {
                            setState(() {
                              _manufacturingDateFrom = d;
                              _currentPage = 1;
                            });
                            _fetchData();
                          },
                          onManufacturingDateToChanged: (d) {
                            setState(() {
                              _manufacturingDateTo = d;
                              _currentPage = 1;
                            });
                            _fetchData();
                          },
                          expiryDateFrom: _expiryDateFrom,
                          expiryDateTo: _expiryDateTo,
                          onExpiryDateFromChanged: (d) {
                            setState(() {
                              _expiryDateFrom = d;
                              _currentPage = 1;
                            });
                            _fetchData();
                          },
                          onExpiryDateToChanged: (d) {
                            setState(() {
                              _expiryDateTo = d;
                              _currentPage = 1;
                            });
                            _fetchData();
                          },
                          onClear: () {
                            setState(() {
                              _searchController.clear();
                              _manufacturerId = null;
                              _supplierId = null;
                              _manufacturingDateFrom = null;
                              _manufacturingDateTo = null;
                              _expiryDateFrom = null;
                              _expiryDateTo = null;
                              _filterPill = FilterPillType.all;
                              _currentPage = 1;
                            });
                            _fetchData();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Inventory',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Manage stock, track expiries, and update details',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: () {
                setState(() => _isFiltersOpen = true);
              },
              icon: const Icon(Icons.filter_list, size: 18),
              label: const Text('Filters'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                side: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.5),
                ),
              ),
            ),
            const SizedBox(width: 12),
            if (!isAuditDepartment(
              ProviderScope.containerOf(context).read(authProvider).staff,
            ))
            ElevatedButton.icon(
              onPressed: () => _showAddMedicineModal(context, theme),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Item'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTable(ThemeData theme) {
    final headerStyle = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.bold,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ResponsiveDataTable(
      child: Scrollbar(
        controller: _horizontalScrollController,
        thumbVisibility: true,
        notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
        child: SingleChildScrollView(
          controller: _horizontalScrollController,
          scrollDirection: Axis.horizontal,
          child: Scrollbar(
            controller: _verticalScrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _verticalScrollController,
              scrollDirection: Axis.vertical,
              child: DataTable(
                sortColumnIndex: _sortColumnIndex,
                sortAscending: _isAscending,
                headingRowColor: WidgetStateProperty.all(
                  theme.colorScheme.surface,
                ),
                dataRowMinHeight: 70,
                dataRowMaxHeight: 70,
                showCheckboxColumn:
                    false, // Hide default checkboxes to match design
                columns: [
                  DataColumn(
                    label: Text('ITEM NAME', style: headerStyle),
                    onSort: (idx, asc) => _onSort(idx, asc, 'itemName'),
                  ),
                  DataColumn(
                    label: Text('MANUFACTURER', style: headerStyle),
                    onSort: (idx, asc) => _onSort(idx, asc, 'manufacturerName'),
                  ),
                  DataColumn(
                    label: Text('STOCK', style: headerStyle),
                    onSort: (idx, asc) => _onSort(idx, asc, 'stock'),
                  ),
                  DataColumn(
                    label: Text('SELLING PRICE', style: headerStyle),
                    onSort: (idx, asc) => _onSort(idx, asc, 'sellingPrice'),
                  ),
                  DataColumn(
                    label: Text('EXPIRY', style: headerStyle),
                    onSort: (idx, asc) => _onSort(idx, asc, 'expiryDate'),
                  ),
                  DataColumn(label: Text('STATUS', style: headerStyle)),
                ],
                rows: _drugs.map((item) {
                  final isSelected = _selectedDrug?.id == item.id;
                  return DataRow(
                    selected: isSelected,
                    onSelectChanged: (selected) {
                      if (selected != null && selected) {
                        _selectDrug(item);
                      }
                    },
                    color: WidgetStateProperty.resolveWith<Color?>((
                      Set<WidgetState> states,
                    ) {
                      if (states.contains(WidgetState.selected)) {
                        return theme.colorScheme.primary.withValues(
                          alpha: 0.05,
                        );
                      }
                      return null; // Use default
                    }),
                    cells: [
                      DataCell(
                        Row(
                          children: [
                            if (isSelected)
                              Container(
                                width: 4,
                                height: 40,
                                color: theme.colorScheme.primary,
                                margin: const EdgeInsets.only(right: 8),
                              ),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.medication,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item.itemName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'ID: ${item.id ?? '—'}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (item.createdByName != null &&
                                    item.createdByName!.trim().isNotEmpty)
                                  Text(
                                    'Created by: ${item.createdByName}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        Text(
                          item.manufacturerName ?? '—',
                          style: TextStyle(color: theme.colorScheme.onSurface),
                        ),
                      ),
                      DataCell(
                        RichText(
                          text: TextSpan(
                            style: theme.textTheme.bodyMedium,
                            children: [
                              TextSpan(
                                text: '${item.displayStock} ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextSpan(
                                text: item.displayUnit,
                                style: TextStyle(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          _formatSellingPrice(item.sellingPrice),
                          style: TextStyle(
                            color: (item.sellingPrice ?? 0) > 0
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                            fontWeight: (item.sellingPrice ?? 0) > 0
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      DataCell(
                        Row(
                          children: [
                            if (item.displayStatus == 'Expiring Soon')
                              const Padding(
                                padding: EdgeInsets.only(right: 4.0),
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.orange,
                                  size: 16,
                                ),
                              ),
                            Text(
                              item.expiryDate != null
                                  ? DateFormatter.monthYear(item.expiryDate!)
                                  : '—',
                              style: TextStyle(
                                color: item.displayStatus == 'Expiring Soon'
                                    ? Colors.orange[800]
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(_buildStatusChip(item.displayStatus)),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatSellingPrice(double? price) {
    if (price == null || price <= 0) return 'Free';
    return price.toFinancial(isMoney: true);
  }

  Widget _buildStatusChip(String status) {
    final scheme = Theme.of(context).colorScheme;
    Color color;
    Color bgColor;

    switch (status) {
      case 'In Stock':
        color = scheme.primary;
        bgColor = scheme.primaryContainer.withValues(alpha: 0.5);
        break;
      case 'Low Stock':
        color = scheme.tertiary;
        bgColor = scheme.tertiaryContainer.withValues(alpha: 0.5);
        break;
      case 'Expiring Soon':
        color = scheme.error;
        bgColor = scheme.errorContainer.withValues(alpha: 0.45);
        break;
      case 'Out of Stock':
        color = scheme.error;
        bgColor = scheme.errorContainer.withValues(alpha: 0.35);
        break;
      default:
        color = scheme.onSurfaceVariant;
        bgColor = scheme.surfaceContainerHighest;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildPagination(ThemeData theme) {
    int totalPages = (_totalItems / _pageSize).ceil();
    if (totalPages == 0) totalPages = 1;
    final start = (_currentPage - 1) * _pageSize + 1;
    final end = (_currentPage * _pageSize).clamp(0, _totalItems);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Showing ${_totalItems == 0 ? 0 : start}–$end of $_totalItems',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Per page:',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: _pageSize,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 10, child: Text('10')),
                  DropdownMenuItem(value: 25, child: Text('25')),
                  DropdownMenuItem(value: 50, child: Text('50')),
                  DropdownMenuItem(value: 100, child: Text('100')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _pageSize = v;
                      _currentPage = 1;
                    });
                    _fetchData();
                  }
                },
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Page $_currentPage of $totalPages',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _currentPage > 1
                    ? () => _onPageChanged(_currentPage - 1)
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _currentPage < totalPages
                    ? () => _onPageChanged(_currentPage + 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Right Panel Details ---

  Widget _buildDetailsPanel(ThemeData theme, PurchaseItem item) {
    final readOnly = isAuditDepartment(
      ProviderScope.containerOf(context).read(authProvider).staff,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.medication,
                  color: theme.colorScheme.primary,
                  size: 32,
                ),
              ),
              if (!readOnly)
              IconButton(
                icon: Icon(
                  Icons.edit,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                onPressed: () => _showEditMedicineModal(context, theme, item),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            item.itemName,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${item.category ?? '—'} • ID: ${item.id ?? '—'}',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
          if (item.createdByName != null &&
              item.createdByName!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Created by: ${item.createdByName}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatusChip(item.displayStatus),
              const SizedBox(width: 8),
              if (item.displayStatus == 'Expiring Soon' &&
                  item.expiryDate != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 14,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Expires in ${item.expiryDate!.difference(DateTime.now()).inDays} days',
                        style: TextStyle(
                          color: Colors.orange[800],
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          _buildStatCard(
            theme,
            'Total Stock',
            '${item.displayStock}',
            item.displayUnit,
          ),
          const SizedBox(height: 16),
          _buildInfoCard(theme, 'Item Details', Icons.inventory_2_outlined, [
            _buildInfoRow('SKU', item.sku ?? '—', isFullWidth: true),
            _buildInfoRow('Unit', item.unitOfMeasure ?? item.unit ?? '—'),
            _buildInfoRow(
              'Selling price',
              _formatSellingPrice(item.sellingPrice),
            ),
            _buildInfoRow(
              'Manufacturer',
              item.manufacturerName ?? item.manufacturerId ?? '—',
              isFullWidth: true,
            ),
            _buildInfoRow(
              'Description',
              item.description ?? '—',
              isFullWidth: true,
            ),
          ]),
          const SizedBox(height: 16),
          _buildInfoCard(theme, 'Stock Locations', Icons.storefront_outlined, [
            ..._buildStockLocationChildren(theme, item),
          ]),
          if (!readOnly) ...[
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _showOrderModal(context, theme, item),
              icon: const Icon(Icons.shopping_cart_outlined, size: 20),
              label: Text('Order ${item.itemName}'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(
    ThemeData theme,
    String title,
    String value,
    String suffix,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              children: [
                TextSpan(text: value),
                TextSpan(
                  text: ' $suffix',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.outline,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    ThemeData theme,
    String title,
    IconData icon,
    List<Widget> children,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isFullWidth = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: isFullWidth ? 12.0 : 0.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildLocationRow(String location, int quantity) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(location, style: TextStyle(color: scheme.onSurface)),
            ],
          ),
          Text(
            quantity.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildStockLocationChildren(ThemeData theme, PurchaseItem item) {
    final id = item.id;
    if (id == null || id.isEmpty) {
      return [
        Text(
          'No stock locations available.',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
      ];
    }

    if (_loadingDrugLocationIds.contains(id)) {
      return const [
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      ];
    }

    final error = _drugLocationErrors[id];
    if (error != null && error.isNotEmpty) {
      return [
        Text(
          error,
          style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
        ),
      ];
    }

    final locations =
        _drugLocationQuantities[id] ?? const <ItemLocationQuantity>[];
    if (locations.isEmpty) {
      return [
        Text(
          'No stock locations available.',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
      ];
    }

    final rows = <Widget>[];
    for (var i = 0; i < locations.length; i++) {
      final loc = locations[i];
      rows.add(_buildLocationRow(loc.locationName, loc.quantity));
      if (i < locations.length - 1) {
        rows.add(const Divider());
      }
    }
    return rows;
  }

  void _showAddMedicineModal(BuildContext context, ThemeData theme) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _AddMedicineDialog(
        theme: theme,
        drugService: _drugService,
        manufacturers: _manufacturers,
        onSaved: () {
          _fetchData();
          _loadFilterOptions();
        },
      ),
    );
  }

  void _showEditMedicineModal(
    BuildContext context,
    ThemeData theme,
    PurchaseItem item,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _AddMedicineDialog(
        theme: theme,
        drugService: _drugService,
        manufacturers: _manufacturers,
        existingItem: item,
        onSaved: () {
          _fetchData();
          _loadFilterOptions();
          if (_selectedDrug?.id == item.id) {
            setState(() {
              _selectedDrug = _drugs.cast<PurchaseItem?>().firstWhere(
                (d) => d?.id == item.id,
                orElse: () => _drugs.isNotEmpty ? _drugs.first : null,
              );
            });
          }
        },
      ),
    );
  }

  void _showOrderModal(
    BuildContext context,
    ThemeData theme,
    PurchaseItem item,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _OrderMedicineDialog(
        theme: theme,
        item: item,
        drugService: _drugService,
        suppliers: _suppliers,
      ),
    );
  }
}

// ─── Add/Edit Medicine dialog (reusable) ───────────────────────────────────

class _AddMedicineDialog extends StatefulWidget {
  const _AddMedicineDialog({
    required this.theme,
    required this.drugService,
    required this.manufacturers,
    this.existingItem,
    required this.onSaved,
  });

  final ThemeData theme;
  final PurchasesApiService drugService;
  final List<PurchasesManufacturer> manufacturers;
  final PurchaseItem? existingItem;
  final VoidCallback onSaved;

  @override
  State<_AddMedicineDialog> createState() => _AddMedicineDialogState();
}

class _AddMedicineDialogState extends State<_AddMedicineDialog> {
  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingItem != null;
    return Dialog(
      insetPadding: const EdgeInsets.all(24.0),
      child: SizedBox(
        width: 800,
        height: 600,
        child: PurchasesAddItemScreen(
          existingItem: widget.existingItem,
          service: widget.drugService,
          onSaved: widget.onSaved,
          key: ValueKey(isEdit ? 'edit-item-dialog' : 'add-item-dialog'),
        ),
      ),
    );
  }
}

// ─── Order medicine dialog ─────────────────────────────────────────────────

class _OrderMedicineDialog extends StatefulWidget {
  const _OrderMedicineDialog({
    required this.theme,
    required this.item,
    required this.drugService,
    required this.suppliers,
  });

  final ThemeData theme;
  final PurchaseItem item;
  final PurchasesApiService drugService;
  final List<PurchasesSupplier> suppliers;

  @override
  State<_OrderMedicineDialog> createState() => _OrderMedicineDialogState();
}

class _OrderMedicineDialogState extends State<_OrderMedicineDialog> {
  String? _supplierId;
  final _quantityCtrl = TextEditingController(text: '1');
  bool _isLoading = false;

  @override
  void dispose() {
    _quantityCtrl.dispose();
    super.dispose();
  }

  Future<void> _createOrder() async {
    if (_supplierId == null || _supplierId!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a Supplier')));
      return;
    }
    final qty = int.tryParse(_quantityCtrl.text);
    if (qty == null || qty < 1) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter a valid quantity')));
      return;
    }
    setState(() => _isLoading = true);
    try {
      // Create a draft purchase order; backend may expect createdById from auth.
      await widget.drugService.createPurchaseOrder(
        PurchaseOrder(
          supplierId: _supplierId!,
          totalAmount: 0,
          createdById: 'current-user', // TODO: from auth
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order created successfully')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text('Order ${widget.item.itemName}'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create a purchase order for ${widget.item.itemName} (${widget.item.itemName}).',
              style: TextStyle(color: scheme.onSurface),
            ),
            const SizedBox(height: 20),
            if (widget.suppliers.isEmpty)
              const Text('No suppliers available.')
            else ...[
              const Text(
                'Supplier',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: _supplierId,
                decoration: InputDecoration(
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('— Select Supplier —'),
                  ),
                  ...widget.suppliers.map(
                    (s) => DropdownMenuItem<String?>(
                      value: s.id,
                      child: Text(s.name),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _supplierId = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _quantityCtrl,
                decoration: const InputDecoration(
                  labelText: 'Quantity',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _createOrder,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Create order'),
        ),
      ],
    );
  }
}
