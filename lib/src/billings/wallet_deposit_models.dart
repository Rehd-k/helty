import 'package:helty/src/core/utils/api_decimal.dart';
import 'package:helty/src/models/staff_attribution.dart';

class WalletDepositUsage {
  const WalletDepositUsage({
    required this.walletTransactionId,
    required this.amount,
    required this.kind,
    required this.reference,
    this.usedAt,
    this.invoiceId,
    this.invoiceNumber,
  });

  final String walletTransactionId;
  final double amount;
  final DateTime? usedAt;
  final String? invoiceId;
  final String? invoiceNumber;
  final String kind;
  final String reference;

  bool get isInvoicePayment =>
      kind == 'invoice_payment' ||
      (invoiceId != null && invoiceId!.trim().isNotEmpty);

  factory WalletDepositUsage.fromJson(Map<String, dynamic> json) {
    return WalletDepositUsage(
      walletTransactionId: _asString(json['walletTransactionId']),
      amount: parseApiDecimal(json['amount']),
      usedAt: _asDate(json['usedAtLocal'] ?? json['usedAt']),
      invoiceId: _nullableString(json['invoiceId']),
      invoiceNumber: _nullableString(json['invoiceNumber']),
      kind: _asString(json['kind'], fallback: 'wallet_debit'),
      reference: _asString(json['reference']),
    );
  }
}

class WalletDepositRow {
  const WalletDepositRow({
    required this.id,
    required this.amount,
    required this.usedAmount,
    required this.remainingAmount,
    required this.status,
    required this.patientUuid,
    required this.patientName,
    required this.usages,
    this.reference,
    this.createdAt,
    this.patientId,
    this.collectedByName,
    this.walletBalance = 0,
  });

  final String id;
  final double amount;
  final double usedAmount;
  final double remainingAmount;
  final String status;
  final String? reference;
  final DateTime? createdAt;
  final String patientUuid;
  final String? patientId;
  final String patientName;
  final String? collectedByName;
  final double walletBalance;
  final List<WalletDepositUsage> usages;

  bool get isUnused => remainingAmount > 0.001 && usedAmount <= 0.001;
  bool get hasRemainingBalance => remainingAmount > 0.001;
  bool get isUsed => usedAmount > 0.001;

  String get statusLabel {
    switch (status.toUpperCase()) {
      case 'FULLY_USED':
        return 'Used';
      case 'PARTIALLY_USED':
        return 'Partly used';
      default:
        return 'Unused';
    }
  }

  factory WalletDepositRow.fromJson(Map<String, dynamic> json) {
    final usagesRaw = json['usages'];
    final collectedBy = json['collectedBy'];
    return WalletDepositRow(
      id: _asString(json['id']),
      amount: parseApiDecimal(json['amount']),
      usedAmount: parseApiDecimal(json['usedAmount']),
      remainingAmount: parseApiDecimal(json['remainingAmount']),
      status: _asString(json['status'], fallback: 'UNUSED'),
      reference: _nullableString(json['reference']),
      createdAt: _asDate(json['createdAtLocal'] ?? json['createdAt']),
      patientUuid: _asString(json['patientUuid'] ?? json['patientId']),
      patientId: _nullableString(json['patientId']),
      patientName: _asString(json['patientName'], fallback: 'Unknown patient'),
      collectedByName: collectedBy is Map
          ? formatStaffName(Map<String, dynamic>.from(collectedBy))
          : null,
      walletBalance: parseApiDecimal(json['walletBalance']),
      usages: usagesRaw is List
          ? usagesRaw
                .whereType<Map>()
                .map(
                  (e) =>
                      WalletDepositUsage.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
    );
  }
}

class WalletDepositListResult {
  const WalletDepositListResult({
    required this.deposits,
    required this.total,
    required this.collected,
    required this.used,
    required this.remaining,
  });

  final List<WalletDepositRow> deposits;
  final int total;
  final double collected;
  final double used;
  final double remaining;

  factory WalletDepositListResult.fromJson(Map<String, dynamic> json) {
    final depositsRaw = json['deposits'] ?? json['data'] ?? json['rows'];
    final summary = json['summary'];
    final summaryMap = summary is Map
        ? Map<String, dynamic>.from(summary)
        : const <String, dynamic>{};
    return WalletDepositListResult(
      deposits: depositsRaw is List
          ? depositsRaw
                .whereType<Map>()
                .map(
                  (e) =>
                      WalletDepositRow.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      total: json['total'] is num
          ? (json['total'] as num).toInt()
          : int.tryParse('${json['total'] ?? 0}') ?? 0,
      collected: parseApiDecimal(summaryMap['collected']),
      used: parseApiDecimal(summaryMap['used']),
      remaining: parseApiDecimal(summaryMap['remaining']),
    );
  }
}

String _asString(dynamic value, {String fallback = ''}) =>
    value == null ? fallback : value.toString();

String? _nullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

DateTime? _asDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}
