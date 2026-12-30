// ignore_for_file: public_member_api_docs

import 'package:helty/src/core/utils/patient_display_name.dart';

/// Mirrors `/appointments` API — aligns with Prisma `Appointment`:
/// id, patientId, date, status, notes?, referral?, createdAt, staffId?,
/// createdById, updatedById?, nested patient/staff/createdBy/updatedBy when included.
class Appointment {
  const Appointment({
    required this.id,
    required this.patientId,
    this.staffId,
    required this.patientFirstName,
    required this.patientLastName,
    this.patientTitle,
    this.patientOtherName,
    this.patientApiDisplayName,
    this.staffFirstName,
    this.staffLastName,
    required this.appointmentDate,
    required this.status,
    this.notes,
    this.reason,
    this.specialty,
    this.visitType,
    this.referral,
    this.createdAt,
    this.updatedAt,
    this.createdById,
    this.updatedById,
    this.createdByFirstName,
    this.createdByLastName,
    this.updatedByFirstName,
    this.updatedByLastName,
    this.hospitalNumber,
    this.visitStage,
    this.consultingRoomName,
    this.visitEncounterId,
    this.queueInvoiceId,
    this.vitals,
  });

  final String? queueInvoiceId;
  final String? hospitalNumber;

  /// Progress of the visit, as computed by `GET /appointments`.
  final String? visitStage;
  final String? consultingRoomName;
  final String? visitEncounterId;
  final Map<String, dynamic>? vitals;

  final String id;
  final String patientId;

  /// Assigned clinician (Prisma `staffId`); optional.
  final String? staffId;

  /// Same as [staffId] — kept for older UI / API field names.
  String? get doctorId => staffId;

  /// Patient name (from nested `patient` or flat legacy fields).
  final String patientFirstName;
  final String patientLastName;
  final String? patientTitle;
  final String? patientOtherName;
  final String? patientApiDisplayName;

  /// Optional staff display (nested `staff` or legacy `doctor`).
  final String? staffFirstName;
  final String? staffLastName;

  final DateTime appointmentDate;
  final String status;
  final String? notes;
  final String? reason;
  final String? specialty;
  final String? visitType;
  final String? referral;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String? createdById;
  final String? updatedById;

  final String? createdByFirstName;
  final String? createdByLastName;
  final String? updatedByFirstName;
  final String? updatedByLastName;

  /// Backwards-compatible aliases for older UI code.
  String get firstName => patientFirstName;
  String get lastName => patientLastName;

  String get patientDisplayName {
    final preferred = preferPatientFormattedName(
      displayName: patientApiDisplayName,
    );
    if (preferred != null) return preferred;
    final formatted = formatPatientDisplayNameOrNull(
      title: patientTitle,
      firstName: patientFirstName,
      otherName: patientOtherName,
      surname: patientLastName,
    );
    return formatted ?? '—';
  }

  /// Doctor / staff column — nested `staff` only (not `createdBy`).
  String get doctorDisplayName {
    final f = staffFirstName?.trim() ?? '';
    final l = staffLastName?.trim() ?? '';
    if (f.isEmpty && l.isEmpty) return '—';
    return displayedPersonName('Dr. ${f.isEmpty ? '' : '$f '}$l');
  }

  /// Creator display from nested `createdBy`. Null when missing.
  String? get createdByDisplayName {
    final f = createdByFirstName?.trim() ?? '';
    final l = createdByLastName?.trim() ?? '';
    final name = '$f $l'.trim();
    return name.isEmpty ? null : displayedPersonName(name);
  }

  String? get specialtyLabel {
    final raw = specialty?.trim();
    if (raw == null || raw.isEmpty) return null;
    return raw
        .split('_')
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String? get visitTypeLabel {
    switch (visitType?.trim().toUpperCase()) {
      case 'IN_PERSON':
        return 'In person';
      case 'TELEMEDICINE':
        return 'Telemedicine';
      default:
        final raw = visitType?.trim();
        if (raw == null || raw.isEmpty) return null;
        return raw;
    }
  }

  /// Last updater display from nested `updatedBy`. Null when missing.
  String? get updatedByDisplayName {
    final f = updatedByFirstName?.trim() ?? '';
    final l = updatedByLastName?.trim() ?? '';
    final name = '$f $l'.trim();
    return name.isEmpty ? null : displayedPersonName(name);
  }

  factory Appointment.fromJson(Map<String, dynamic> json) {
    final patient = json['patient'];
    String pf = '';
    String pl = '';
    String? pt;
    String? po;
    String? apiName;
    if (patient is Map) {
      final m = Map<String, dynamic>.from(patient);
      pf = (m['firstName'] ?? '').toString();
      pl = (m['surname'] ?? m['lastName'] ?? '').toString();
      pt = m['title']?.toString();
      po = m['otherName']?.toString();
      apiName = preferPatientFormattedName(
        patientName: m['patientName']?.toString(),
        name: m['name']?.toString(),
        displayName: m['displayName']?.toString(),
      );
    }
    if (pf.isEmpty) pf = (json['firstName'] ?? '').toString();
    if (pl.isEmpty) pl = (json['lastName'] ?? json['surname'] ?? '').toString();
    apiName ??= preferPatientFormattedName(
      patientName: json['patientName']?.toString(),
      displayName: json['displayName']?.toString(),
    );

    final staff = json['staff'] ?? json['doctor'];
    String? sf;
    String? sl;
    if (staff is Map) {
      final m = Map<String, dynamic>.from(staff);
      sf = m['firstName']?.toString();
      sl = m['lastName']?.toString();
    }

    final createdBy = json['createdBy'];
    String? cbf;
    String? cbl;
    if (createdBy is Map) {
      final m = Map<String, dynamic>.from(createdBy);
      cbf = m['firstName']?.toString();
      cbl = m['lastName']?.toString();
    }

    final updatedBy = json['updatedBy'];
    String? ubf;
    String? ubl;
    if (updatedBy is Map) {
      final m = Map<String, dynamic>.from(updatedBy);
      ubf = m['firstName']?.toString();
      ubl = m['lastName']?.toString();
    }

    final pid = json['patientId']?.toString() ?? '';
    final sid =
        json['staffId']?.toString() ?? json['doctorId']?.toString();

    final dateRaw = json['date'] ??
        json['appointmentDate'] ??
        json['startTime'] ??
        json['scheduledAt'];
    final parsed = dateRaw != null ? DateTime.tryParse(dateRaw.toString()) : null;

    return Appointment(
      id: json['id']?.toString() ?? '',
      patientId: pid,
      staffId: sid,
      patientFirstName: pf,
      patientLastName: pl,
      patientTitle: pt,
      patientOtherName: po,
      patientApiDisplayName: apiName,
      staffFirstName: sf,
      staffLastName: sl,
      appointmentDate: parsed ?? DateTime.fromMillisecondsSinceEpoch(0),
      status: (json['status'] ?? 'UNKNOWN').toString(),
      notes: _nullableText(json['notes']),
      reason: _nullableText(json['reason']),
      specialty: _nullableText(json['specialty']),
      visitType: _nullableText(json['visitType']),
      referral: _nullableText(json['referral']),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      createdById: json['createdById']?.toString(),
      updatedById: json['updatedById']?.toString(),
      createdByFirstName: cbf,
      createdByLastName: cbl,
      updatedByFirstName: ubf,
      updatedByLastName: ubl,
      hospitalNumber: patient is Map
          ? _nullableText(patient['patientId'])
          : null,
      visitStage: _nullableText(json['visitStage']),
      consultingRoomName: json['consultingRoom'] is Map
          ? _nullableText((json['consultingRoom'] as Map)['name'])
          : null,
      visitEncounterId: _nullableText(json['visitEncounterId']),
      queueInvoiceId: _nullableText(json['queueInvoiceId']),
      vitals: json['vitals'] is Map
          ? Map<String, dynamic>.from(json['vitals'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        if (staffId != null) 'staffId': staffId,
        'firstName': patientFirstName,
        'lastName': patientLastName,
        'date': appointmentDate.toUtc().toIso8601String(),
        'appointmentDate': appointmentDate.toUtc().toIso8601String(),
        'status': status,
        if (notes != null) 'notes': notes,
        if (reason != null) 'reason': reason,
        if (specialty != null) 'specialty': specialty,
        if (visitType != null) 'visitType': visitType,
        if (referral != null) 'referral': referral,
        if (createdAt != null) 'createdAt': createdAt!.toUtc().toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
        if (createdById != null) 'createdById': createdById,
        if (updatedById != null) 'updatedById': updatedById,
      };
}

String? _nullableText(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
