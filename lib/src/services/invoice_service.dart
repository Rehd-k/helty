import 'package:dio/dio.dart';
import 'package:helty/src/models/discount_policy_models.dart';
import 'package:helty/src/models/service_model.dart';
import '../billings/wallet_deposit_models.dart';
import '../models/invoice.dart';
import '../models/invoice_billing_models.dart';
import '../models/invoice_by_service_category_row.dart';
import '../models/paid_without_encounter_invoice.dart';
import 'api_service.dart';

class InvoiceService {
  InvoiceService() : _dio = ApiService().dio;
  final Dio _dio;

  static const _kSplitInvoiceFallbackError = 'Unable to split invoice';

  List<dynamic> _extractList(dynamic data, {String? key}) {
    if (data is List<dynamic>) return data;
    if (data is Map<String, dynamic>) {
      final candidates = [
        if (key != null) data[key],
        data['data'],
        data['items'],
        data['invoices'],
        data['results'],
        data['rows'],
        data['patients'],
        data['payments'],
        data['transactions'],
      ];
      for (final entry in candidates) {
        if (entry is List) return entry;
      }
    }
    return const [];
  }

  String _dioMessage(DioException e, String fallback) {
    final payload = e.response?.data;
    if (payload is Map) {
      final msg = payload['message'];
      if (msg != null) return msg.toString();
      final err = payload['error'];
      if (err != null) return err.toString();
    } else if (payload is String && payload.trim().isNotEmpty) {
      return payload;
    }
    return e.message ?? fallback;
  }

  // ── Get all invoices (with optional filters) ──
  Future<List<Invoice>> getInvoices({
    String? patientId,
    String? status,
    String? query,
    String? category,
    DateTime? from,
    DateTime? to,
    int page = 1,
    int limit = 100,
    bool allowIP = true,
  }) async {
    try {
      final response = await _dio.get(
        '/invoices',
        queryParameters: {
          'patientId': ?patientId,
          'status': ?status,
          if (query != null && query.isNotEmpty) 'query': query,
          if (category != null && category.isNotEmpty) 'category': category,
          // Use full ISO-8601 strings (UTC) for NestJS-friendly date parsing
          if (from != null) 'fromDate': from.toUtc().toIso8601String(),
          if (to != null) 'toDate': to.toUtc().toIso8601String(),
          'page': page,
          'limit': limit,
          if (allowIP) 'allowIP': allowIP,
        },
      );

      final list = _extractList(response.data, key: 'invoices');
      return list
          .map((json) => Invoice.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Failed to load invoices: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  /// Waiting patients filtered by service category
  /// (`GET /invoices/by-service-categories?category=`).
  /// Does not force `status=PAID` so unpaid rows remain visible.
  Future<List<InvoiceByServiceCategoryRow>> fetchByServiceCategories({
    required String category,
    DateTime? fromDate,
    DateTime? toDate,
    String? search,
    int skip = 0,
    int take = 20,
  }) async {
    try {
      final now = DateTime.now();
      final from = fromDate ?? DateTime(now.year, now.month, now.day);
      final to =
          toDate ?? DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
      final q = search?.trim() ?? '';
      final pageTake = take.clamp(1, 20);
      final pageSkip = skip < 0 ? 0 : skip;

      final response = await _dio.get(
        '/invoices/by-service-categories',
        queryParameters: {
          'category': category.trim(),
          'fromDate': from.toUtc().toIso8601String(),
          'toDate': to.toUtc().toIso8601String(),
          'skip': '$pageSkip',
          'take': '$pageTake',
          // Single OR search — do not AND transactionId/patientName/invoiceId.
          if (q.isNotEmpty) 'search': q,
        },
      );

      final list = _extractList(response.data, key: 'invoices');
      final rows = <InvoiceByServiceCategoryRow>[];
      for (final e in list) {
        if (e is! Map) continue;
        try {
          rows.add(
            InvoiceByServiceCategoryRow.fromJson(Map<String, dynamic>.from(e)),
          );
        } catch (_) {
          // Skip malformed rows; keep the rest of the table usable.
        }
      }
      return rows;
    } on DioException catch (e) {
      throw Exception(
        'Failed to load waiting patients: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  /// Consumable consultation credit only (`GET /invoices/paid-without-encounter?patientId=`).
  /// Date range query params are ignored when `patientId` is set.
  Future<List<PaidWithoutEncounterInvoice>> fetchPaidWithoutEncounter({
    required String patientId,
  }) async {
    try {
      final response = await _dio.get(
        '/invoices/paid-without-encounter',
        queryParameters: {'patientId': patientId.trim()},
      );
      final list = _extractList(response.data, key: 'invoices');
      return _parsePaidWithoutEncounterList(list);
    } on DioException catch (e) {
      throw Exception(
        'Failed to load paid invoices: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  /// Waiting-room / front-desk queue (`GET /invoices/paid-without-encounter` without patientId).
  /// Defaults [fromDate]/[toDate] to today when omitted.
  Future<PaginatedPaidWithoutEncounterInvoices> fetchPaidWithoutEncounterQueue({
    DateTime? fromDate,
    DateTime? toDate,
    bool allowIP = false,
    int skip = 0,
    int take = 20,
  }) async {
    try {
      final now = DateTime.now();
      final from = fromDate ?? DateTime(now.year, now.month, now.day);
      final to =
          toDate ?? DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

      final response = await _dio.get(
        '/invoices/paid-without-encounter',
        queryParameters: {
          'fromDate': from.toUtc().toIso8601String(),
          'toDate': to.toUtc().toIso8601String(),
          'allowIP': allowIP,
          'skip': skip,
          'take': take,
        },
      );
      final body = response.data;
      final list = _extractList(body, key: 'invoices');
      final total = body is Map<String, dynamic>
          ? (body['total'] as num?)?.toInt() ?? list.length
          : list.length;

      return PaginatedPaidWithoutEncounterInvoices(
        invoices: _parsePaidWithoutEncounterList(list),
        total: total,
        skip: skip,
        take: take,
      );
    } on DioException catch (e) {
      throw Exception(
        'Failed to load waiting-room invoices: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  List<PaidWithoutEncounterInvoice> _parsePaidWithoutEncounterList(
    List<dynamic> list,
  ) {
    final results = <PaidWithoutEncounterInvoice>[];
    for (final entry in list) {
      if (entry is! Map) continue;
      try {
        results.add(
          PaidWithoutEncounterInvoice.fromJson(
            Map<String, dynamic>.from(entry),
          ),
        );
      } catch (_) {
        // Skip malformed rows.
      }
    }
    return results;
  }

  // ── Get single invoice by ID ──
  Future<Invoice> getInvoice(String id) async {
    try {
      final response = await _dio.get('/invoices/$id');
      return Invoice.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(
        'Failed to load invoice: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<List<Invoice>> getPatientInvoices(
    String patientId, [
    String? select,
  ]) async {
    try {
      final response = await _dio.get(
        '/invoices/patient/$patientId',
        queryParameters: select != null ? {'select': select} : null,
      );
      final list = _extractList(response.data, key: 'invoices');
      return list
          .whereType<Map>()
          .map((json) => Invoice.fromJson(Map<String, dynamic>.from(json)))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Failed to load patient invoices: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  /// Patient billing account: invoices plus nested payment history from the same payload.
  Future<({List<Invoice> invoices, List<PatientAccountPayment> payments})>
  getPatientBillingAccount(String patientId) async {
    try {
      final response = await _dio.get('/invoices/patient/$patientId');
      final list = _extractList(response.data, key: 'invoices');
      final invoices = <Invoice>[];
      final payments = <PatientAccountPayment>[];
      for (final raw in list) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);
        final invoice = Invoice.fromJson(map);
        invoices.add(invoice);
        final paysRaw = map['payments'];
        if (paysRaw is! List) continue;
        for (final payRaw in paysRaw) {
          if (payRaw is! Map) continue;
          final payMap = Map<String, dynamic>.from(payRaw);
          payMap['invoice'] ??= {
            'id': invoice.id,
            'invoiceID': invoice.invoiceDisplayId,
            'status': invoice.status,
            'invoiceItems': map['invoiceItems'],
          };
          payments.add(PatientAccountPayment.fromJson(payMap));
        }
      }
      payments.sort((a, b) {
        final aAt = a.paidAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bAt = b.paidAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bAt.compareTo(aAt);
      });
      return (invoices: invoices, payments: payments);
    } on DioException catch (e) {
      throw Exception(
        'Failed to load patient billing account: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingInvoiceDetail> getBillingInvoice(String invoiceId) async {
    try {
      final response = await _dio.get('/invoices/$invoiceId');
      final payload = response.data as Map<String, dynamic>;
      return BillingInvoiceDetail.fromJson(payload);
    } on DioException catch (e) {
      throw Exception(
        'Failed to load invoice detail: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<Invoice> createInvoice({
    required String patientId,
    required String status,
    required List<Map<String, dynamic>>
    items, // [{serviceId, quantity, priceAtTime?}]
    String? staffId,
  }) async {
    try {
      final response = await _dio.post(
        '/invoices',
        data: {
          'patientId': patientId,
          'status': status,
          'staffId': staffId,
          'items': items, // backend should create InvoiceItems
        },
      );

      return Invoice.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(
        'Failed to create invoice: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingInvoiceDetail> createBillingInvoice({
    required String patientId,
    String? staffId,
    String? encounterId,
  }) async {
    try {
      final response = await _dio.post(
        '/invoices',
        data: {
          'patientId': patientId,
          if (staffId != null && staffId.isNotEmpty) 'staffId': staffId,
          if (encounterId != null && encounterId.isNotEmpty)
            'encounterId': encounterId,
        },
      );
      return BillingInvoiceDetail.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw Exception(
        'Failed to create billing invoice: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  // ── Add item to existing invoice ──
  Future<ServiceModel> addItemToInvoice({
    required String invoiceId,
    required String serviceId,
    required int quantity,
    required double priceAtTime,
  }) async {
    try {
      final response = await _dio.post(
        '/invoices/$invoiceId/items',
        data: {
          'serviceId': serviceId,
          'quantity': quantity,
          'priceAtTime': priceAtTime,
        },
      );

      return ServiceModel.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception('Failed to add item: ${_dioMessage(e, 'Unknown error')}');
    }
  }

  Future<BillingInvoiceDetail> addBillingItem({
    required String invoiceId,
    required AddInvoiceItemPayload payload,
  }) async {
    try {
      await _dio.post('/invoices/$invoiceId/items', data: payload.toJson());
      return await getBillingInvoice(invoiceId);
    } on DioException catch (e) {
      throw Exception(
        'Failed to add invoice item: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingInvoiceDetail> pauseRecurringItem({
    required String invoiceId,
    required String itemId,
  }) async {
    try {
      await _dio.post('/invoices/$invoiceId/items/$itemId/pause');
      return await getBillingInvoice(invoiceId);
    } on DioException catch (e) {
      throw Exception(
        'Failed to pause recurring item: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingInvoiceDetail> resumeRecurringItem({
    required String invoiceId,
    required String itemId,
  }) async {
    try {
      await _dio.post('/invoices/$invoiceId/items/$itemId/resume');
      return await getBillingInvoice(invoiceId);
    } on DioException catch (e) {
      throw Exception(
        'Failed to resume recurring item: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  /// Delete a recurring line and re-add with a new [payload] (new start date).
  ///
  /// When [pauseAfterReAdd] is true, pauses the newly created line so paused
  /// lines stay paused after the start date is changed.
  Future<BillingInvoiceDetail> replaceRecurringBillingItem({
    required String invoiceId,
    required String itemId,
    required Set<String> existingItemIds,
    required AddInvoiceItemPayload payload,
    bool pauseAfterReAdd = false,
  }) async {
    await deleteItem(invoiceId, itemId);
    var detail = await addBillingItem(invoiceId: invoiceId, payload: payload);
    final serviceId = payload.serviceId?.trim() ?? '';
    final newLine = findReplacedRecurringLine(
      detail: detail,
      existingItemIds: existingItemIds,
      serviceId: serviceId,
    );
    if (pauseAfterReAdd && newLine != null) {
      detail = await pauseRecurringItem(
        invoiceId: invoiceId,
        itemId: newLine.id,
      );
    }
    return detail;
  }

  /// Picks the new recurring line after [replaceRecurringBillingItem].
  static BillingInvoiceItem? findReplacedRecurringLine({
    required BillingInvoiceDetail detail,
    required Set<String> existingItemIds,
    required String serviceId,
  }) {
    final sid = serviceId.trim();
    if (sid.isEmpty) return null;
    final candidates = detail.invoiceItems
        .where(
          (i) =>
              !existingItemIds.contains(i.id) &&
              i.isRecurringDaily &&
              i.serviceId.trim() == sid,
        )
        .toList();
    if (candidates.isEmpty) return null;
    if (candidates.length == 1) return candidates.first;
    candidates.sort((a, b) {
      final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });
    return candidates.first;
  }

  Future<BillingInvoiceDetail> recordInvoicePayment({
    required String invoiceId,
    required RecordPaymentPayload payload,
  }) async {
    try {
      final response = await _dio.post(
        '/invoices/$invoiceId/payments',
        data: payload.toJson(),
      );
      if (response.data is Map<String, dynamic>) {
        return BillingInvoiceDetail.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      return await getBillingInvoice(invoiceId);
    } on DioException catch (e) {
      throw Exception(
        'Failed to record payment: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  /// Allocates a billing payment to specific invoice lines (partial line pay).
  /// See `POST /invoices/:invoiceId/allocate-item-payments`.
  Future<BillingInvoiceDetail> allocateInvoiceItemPayments({
    required String invoiceId,
    required AllocateInvoiceItemPaymentsPayload payload,
  }) async {
    try {
      final response = await _dio.post(
        '/invoices/$invoiceId/allocate-item-payments',
        data: payload.toJson(),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final inv = data['invoice'];
        if (inv is Map<String, dynamic>) {
          return BillingInvoiceDetail.fromJson(inv);
        }
        return BillingInvoiceDetail.fromJson(data);
      }
      return await getBillingInvoice(invoiceId);
    } on DioException catch (e) {
      throw Exception(
        'Failed to allocate item payment: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<({Invoice original, Invoice splitOff})> splitInvoice({
    required String invoiceId,
    required List<String> invoiceItemIds,
  }) async {
    try {
      final response = await _dio.post(
        '/invoices/$invoiceId/split',
        data: {'invoiceItemIds': invoiceItemIds},
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw Exception(_kSplitInvoiceFallbackError);
      }

      final originalRaw = data['original'];
      final splitOffRaw = data['splitOff'];
      if (originalRaw is! Map || splitOffRaw is! Map) {
        throw Exception(_kSplitInvoiceFallbackError);
      }

      return (
        original: Invoice.fromJson(Map<String, dynamic>.from(originalRaw)),
        splitOff: Invoice.fromJson(Map<String, dynamic>.from(splitOffRaw)),
      );
    } on DioException catch (e) {
      final msg = _dioMessage(e, _kSplitInvoiceFallbackError);
      throw Exception(msg.isEmpty ? _kSplitInvoiceFallbackError : msg);
    } catch (_) {
      throw Exception(_kSplitInvoiceFallbackError);
    }
  }

  Future<List<InvoiceCoverage>> getInvoiceCoverages(String invoiceId) async {
    try {
      final response = await _dio.get('/invoices/$invoiceId/coverages');
      final list = _extractList(response.data, key: 'coverages');
      return list
          .whereType<Map>()
          .map((e) => InvoiceCoverage.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Failed to load invoice coverages: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingInvoiceDetail> applyHmoCoverage({
    required String invoiceId,
    String scope = 'INVOICE',
    List<String>? itemIds,
    double? percentOverride,
    String? notes,
  }) async {
    try {
      final normalizedScope = scope.trim().toUpperCase();
      final data = <String, dynamic>{'scope': normalizedScope};
      if (normalizedScope == 'ITEM') {
        final ids = (itemIds ?? const [])
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (ids.isEmpty) {
          throw Exception('itemIds is required when scope is ITEM');
        }
        data['itemIds'] = ids;
      }
      if (percentOverride != null) data['percentOverride'] = percentOverride;
      if (notes != null && notes.trim().isNotEmpty) {
        data['notes'] = notes.trim();
      }

      final response = await _dio.post(
        '/invoices/$invoiceId/coverages/hmo',
        data: data,
      );
      final body = response.data;
      if (body is Map) {
        return BillingInvoiceDetail.fromJson(Map<String, dynamic>.from(body));
      }
      return await getBillingInvoice(invoiceId);
    } on DioException catch (e) {
      throw Exception(
        'Failed to apply HMO coverage: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingInvoiceDetail> applyDiscountCoverage({
    required String invoiceId,
    required String policyId,
    String scope = 'INVOICE',
    List<String>? itemIds,
    double? valueOverride,
    String? notes,
  }) async {
    try {
      await _dio.post(
        '/invoices/$invoiceId/coverages/discount',
        data: {
          'policyId': policyId,
          'scope': scope,
          if (itemIds != null && itemIds.isNotEmpty) 'itemIds': itemIds,
          'valueOverride': ?valueOverride,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes,
        },
      );
      return await getBillingInvoice(invoiceId);
    } on DioException catch (e) {
      throw Exception(
        'Failed to apply discount coverage: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingInvoiceDetail> reverseCoverage({
    required String invoiceId,
    required String coverageId,
    String? reason,
  }) async {
    try {
      await _dio.delete(
        '/invoices/$invoiceId/coverages/$coverageId',
        data: {
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason,
        },
      );
      return await getBillingInvoice(invoiceId);
    } on DioException catch (e) {
      throw Exception(
        'Failed to reverse coverage: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<List<DiscountPolicy>> getActiveDiscountPolicies() async {
    try {
      final response = await _dio.get(
        '/discount-policies',
        queryParameters: {'active': true},
      );
      final list = _extractList(response.data, key: 'discountPolicies');
      return list
          .whereType<Map>()
          .map((e) => DiscountPolicy.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Failed to load active discount policies: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<List<BillingInvoicePayment>> getInvoicePayments(
    String invoiceId,
  ) async {
    try {
      final response = await _dio.get('/invoices/$invoiceId/payments');
      final list = _extractList(response.data, key: 'payments');
      return list
          .whereType<Map>()
          .map(
            (e) => BillingInvoicePayment.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Failed to load payments: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  /// Staff ledger payments for one patient (`GET /invoices/payments?patientId=`).
  /// Omits date params so the API returns full history.
  Future<List<PatientAccountPayment>> getPatientPayments(
    String patientId, {
    int skip = 0,
    int take = 500,
  }) async {
    try {
      final response = await _dio.get(
        '/invoices/payments',
        queryParameters: {'patientId': patientId, 'skip': skip, 'take': take},
      );
      final list = _extractList(response.data, key: 'payments');
      return list
          .whereType<Map>()
          .map(
            (e) => PatientAccountPayment.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Failed to load patient payments: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingWallet> getWallet(String patientId) async {
    try {
      final response = await _dio.get('/invoices/wallets/$patientId');
      return BillingWallet.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception(
        'Failed to load wallet: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<WalletDepositResponse> depositToWallet({
    required String patientId,
    required WalletDepositPayload payload,
  }) async {
    try {
      final response = await _dio.post(
        '/invoices/wallets/$patientId/deposits',
        data: payload.toJson(),
      );
      return WalletDepositResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw Exception(
        'Failed to deposit to wallet: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<WalletAdjustResponse> adjustWallet({
    required String patientId,
    required WalletAdjustPayload payload,
  }) async {
    try {
      final response = await _dio.post(
        '/invoices/wallets/$patientId/adjustments',
        data: payload.toJson(),
      );
      return WalletDepositResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw Exception(
          'You do not have permission to adjust this patient wallet.',
        );
      }
      throw Exception(
        'Failed to adjust wallet: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<BillingPaymentDetail> getPaymentDetail(String paymentId) async {
    try {
      final response = await _dio.get('/invoices/payments/$paymentId');
      return BillingPaymentDetail.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw Exception(
          'You do not have permission to view this payment receipt.',
        );
      }
      throw Exception(
        'Failed to load payment detail: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<WalletDepositListResult> listWalletDeposits({
    String? q,
    DateTime? fromDate,
    DateTime? toDate,
    int skip = 0,
    int take = 500,
  }) async {
    try {
      final response = await _dio.get(
        '/invoices/wallet-deposits',
        queryParameters: {
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          if (fromDate != null) 'fromDate': fromDate.toIso8601String(),
          if (toDate != null) 'toDate': toDate.toIso8601String(),
          'skip': skip,
          'take': take,
        },
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return WalletDepositListResult.fromJson(data);
      }
      if (data is Map) {
        return WalletDepositListResult.fromJson(
          Map<String, dynamic>.from(data),
        );
      }
      throw Exception('Unexpected wallet deposits response');
    } on DioException catch (e) {
      throw Exception(
        'Failed to load wallet deposits: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<List<BillingWalletTransaction>> getWalletTransactions(
    String patientId,
  ) async {
    try {
      final response = await _dio.get(
        '/invoices/wallets/$patientId/transactions',
      );
      final list = _extractList(response.data, key: 'transactions');
      return list
          .whereType<Map>()
          .map(
            (e) =>
                BillingWalletTransaction.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Failed to load wallet transactions: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  // ── Update invoice status (e.g. mark as paid) ──
  Future<Invoice> updateInvoiceStatus({
    required String id,
    required String status,
    String? transactionId,
  }) async {
    try {
      final response = await _dio.patch(
        '/invoices/$id',
        data: {'status': status, 'transactionId': ?transactionId},
      );
      return Invoice.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(
        'Failed to update status: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  // ── Delete invoice ── (soft or hard – depending on backend)
  Future<void> deleteInvoice(String id) async {
    try {
      await _dio.delete('/invoices/$id');
    } on DioException catch (e) {
      throw Exception(
        'Failed to delete invoice: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  // ── Delete single item ──
  Future<void> deleteItem(String invoiceId, String itemId) async {
    try {
      await _dio.delete('/invoices/$invoiceId/items/$itemId');
    } on DioException catch (e) {
      throw Exception(
        'Failed to delete item: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  // ── Invoice item refund requests ──
  Future<void> submitItemRefundRequest({
    required String invoiceId,
    required String itemId,
    required String reason,
  }) async {
    try {
      await _dio.post(
        '/invoices/$invoiceId/items/$itemId/refund-requests',
        data: {'reason': reason.trim()},
      );
    } on DioException catch (e) {
      throw InvoiceRefundRequestException(
        statusCode: e.response?.statusCode,
        message: _dioMessage(e, 'Failed to submit refund request'),
      );
    }
  }

  Future<void> cancelItemRefundRequest({
    required String invoiceId,
    required String itemId,
    required String requestId,
  }) async {
    try {
      await _dio.delete(
        '/invoices/$invoiceId/items/$itemId/refund-requests/$requestId',
      );
    } on DioException catch (e) {
      throw Exception(
        'Failed to cancel refund request: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }

  Future<List<BillingInvoiceRefundRequest>> getInvoiceRefundRequests(
    String invoiceId,
  ) async {
    try {
      final response = await _dio.get('/invoices/$invoiceId/refund-requests');
      return _extractList(response.data, key: 'requests')
          .whereType<Map>()
          .map(
            (e) => BillingInvoiceRefundRequest.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    } on DioException catch (e) {
      throw Exception(
        'Failed to load refund requests: ${_dioMessage(e, 'Unknown error')}',
      );
    }
  }
}

class InvoiceRefundRequestException implements Exception {
  InvoiceRefundRequestException({this.statusCode, required this.message});

  final int? statusCode;
  final String message;

  @override
  String toString() => message;
}
