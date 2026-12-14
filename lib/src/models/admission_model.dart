import '../core/utils/patient_display_name.dart';
import '../paitients/patient_model.dart';
import 'admission_billing_clearance_models.dart';
import 'medication_order_model.dart';
import 'patient_vitals_model.dart';
import 'staff_attribution.dart';

/// One location-change event from `AdmissionWardHistory`.
class AdmissionWardHistoryEntry {
  const AdmissionWardHistoryEntry({
    required this.id,
    this.fromWardId,
    this.fromWardName,
    this.toWardId,
    this.toWardName,
    this.fromBedId,
    this.fromBedNumber,
    this.toBedId,
    this.toBedNumber,
    this.reason,
    this.changedAt,
    this.changedByName,
  });

  final String id;
  final String? fromWardId;
  final String? fromWardName;
  final String? toWardId;
  final String? toWardName;
  final String? fromBedId;
  final String? fromBedNumber;
  final String? toBedId;
  final String? toBedNumber;
  final String? reason;
  final DateTime? changedAt;
  final String? changedByName;

  factory AdmissionWardHistoryEntry.fromJson(Map<String, dynamic> json) {
    DateTime? parseDt(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    String? nestedName(dynamic raw, String key) {
      if (raw is Map) {
        final v = raw[key]?.toString().trim();
        if (v != null && v.isNotEmpty) return v;
      }
      return null;
    }

    return AdmissionWardHistoryEntry(
      id: json['id']?.toString() ?? '',
      fromWardId: json['fromWardId']?.toString(),
      fromWardName: nestedName(json['fromWard'], 'name'),
      toWardId: json['toWardId']?.toString(),
      toWardName: nestedName(json['toWard'], 'name'),
      fromBedId: json['fromBedId']?.toString(),
      fromBedNumber: nestedName(json['fromBed'], 'bedNumber'),
      toBedId: json['toBedId']?.toString(),
      toBedNumber: nestedName(json['toBed'], 'bedNumber'),
      reason: json['reason']?.toString(),
      changedAt: parseDt(json['changedAt']),
      changedByName: formatStaffName(
        json['changedBy'] is Map
            ? Map<String, dynamic>.from(json['changedBy'] as Map)
            : null,
      ),
    );
  }
}

/// Computed stay segment from backend `wardStaySegments`.
class WardStaySegment {
  const WardStaySegment({
    this.wardId,
    this.wardName,
    this.bedId,
    this.bedNumber,
    this.fromAt,
    this.toAt,
    this.ongoing = false,
    this.durationMs = 0,
    this.durationDays = 0,
    this.durationHours = 0,
    this.durationLabel,
    this.reason,
  });

  final String? wardId;
  final String? wardName;
  final String? bedId;
  final String? bedNumber;
  final DateTime? fromAt;
  final DateTime? toAt;
  final bool ongoing;
  final int durationMs;
  final int durationDays;
  final int durationHours;
  final String? durationLabel;
  final String? reason;

  String get wardDisplay {
    final w = wardName?.trim();
    if (w != null && w.isNotEmpty) return w;
    return '—';
  }

  String get bedDisplay {
    final b = bedNumber?.trim();
    if (b != null && b.isNotEmpty) return b;
    return '—';
  }

  factory WardStaySegment.fromJson(Map<String, dynamic> json) {
    DateTime? parseDt(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    int asInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? 0;
    }

    return WardStaySegment(
      wardId: json['wardId']?.toString(),
      wardName: json['wardName']?.toString(),
      bedId: json['bedId']?.toString(),
      bedNumber: json['bedNumber']?.toString(),
      fromAt: parseDt(json['fromAt']),
      toAt: parseDt(json['toAt']),
      ongoing: json['ongoing'] == true,
      durationMs: asInt(json['durationMs']),
      durationDays: asInt(json['durationDays']),
      durationHours: asInt(json['durationHours']),
      durationLabel: json['durationLabel']?.toString(),
      reason: json['reason']?.toString(),
    );
  }
}

/// Nested `attendingDoctor` on GET `/admissions/:id`.
class AttendingDoctorSummary {
  const AttendingDoctorSummary({
    this.id,
    this.firstName,
    this.lastName,
    this.staffId,
  });

  final String? id;
  final String? firstName;
  final String? lastName;
  final String? staffId;

  String get displayName {
    final fn = firstName?.trim() ?? '';
    final ln = lastName?.trim() ?? '';
    if (fn.isEmpty && ln.isEmpty) return '';
    return displayedPersonName('$fn $ln');
  }

  factory AttendingDoctorSummary.fromJson(Map<String, dynamic> json) {
    return AttendingDoctorSummary(
      id: json['id']?.toString(),
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
      staffId: json['staffId']?.toString(),
    );
  }
}

/// Inpatient admission as returned by GET/POST/PATCH `/admissions`.
class AdmissionModel {
  const AdmissionModel({
    required this.id,
    required this.patientId,
    required this.patient,
    this.encounterId,
    this.patientVitals = const [],
    this.admissionDate,
    this.dischargeDate,
    this.admissionDateTime,
    this.dischargeDateTime,
    this.room,
    this.reason,
    this.admissionReason,
    this.admissionType,
    this.ward,
    this.wardId,
    this.bedId,

    /// Bed label for UI (from nested `bed.bedNumber` or legacy `bedPreference`).
    this.bedPreference,
    this.primaryDiagnosis,
    this.provisionalDiagnosis,
    this.expectedLOS,
    this.isolationRequired = false,
    this.specialInstructions,
    required this.status,
    this.attendingDoctorId,
    this.admittedByDoctorId,
    this.createdById,
    this.updatedById,
    this.createdByName,
    this.updatedByName,
    this.dischargeSummary,
    this.outcome,
    this.otherImportantNotes,
    this.createdAt,
    this.updatedAt,
    this.wardEntity,
    this.bed,
    this.encounter,
    this.attendingDoctor,
    this.clinicallyDischargedBy,
    this.clinicallyDischargedAt,
    this.billingClearedAt,
    this.billingClearedBy,
    this.nursesClearedAt,
    this.nursesClearedBy,
    this.billing,
    this.encounterMedicationOrders = const [],
    this.wardHistory = const [],
    this.wardStaySegments = const [],
  });

  final String id;
  final String patientId;

  /// Present on create-from-encounter flows; may be absent when `encounter` is null.
  final String? encounterId;

  final Patient patient;
  final List<PatientVitalsModel> patientVitals;

  final DateTime? admissionDate;
  final DateTime? dischargeDate;
  final DateTime? admissionDateTime;
  final DateTime? dischargeDateTime;

  final String? room;
  final String? reason;
  final String? admissionReason;
  final String? admissionType;

  final String? ward;
  final String? wardId;
  final String? bedId;
  final String? bedPreference;

  final String? primaryDiagnosis;

  /// Kept for screens that predate `primaryDiagnosis`; filled from API in [fromJson].
  final String? provisionalDiagnosis;

  final String? expectedLOS;
  final bool isolationRequired;
  final String? specialInstructions;

  final String status;

  final String? attendingDoctorId;
  final String? admittedByDoctorId;
  final String? createdById;
  final String? updatedById;
  final String? createdByName;
  final String? updatedByName;

  final String? dischargeSummary;
  final String? outcome;
  final String? otherImportantNotes;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Raw `wardEntity` object when included (id, name, capacity, type, …).
  final Map<String, dynamic>? wardEntity;

  /// Raw `bed` object when included (id, bedNumber, wardId, …).
  final Map<String, dynamic>? bed;

  /// Raw `encounter` when included (often null after admission is persisted).
  final Map<String, dynamic>? encounter;

  /// When API includes `attendingDoctor` (name/staff id).
  final AttendingDoctorSummary? attendingDoctor;

  /// Set on clinical discharge.
  final AttendingDoctorSummary? clinicallyDischargedBy;

  final DateTime? clinicallyDischargedAt;

  /// Set when billing clears (or auto-finalizes when already paid).
  final DateTime? billingClearedAt;

  final AttendingDoctorSummary? billingClearedBy;

  /// Set when nursing clears the patient for physical discharge.
  final DateTime? nursesClearedAt;

  final AttendingDoctorSummary? nursesClearedBy;

  /// Billing snapshot when included on admission responses.
  final AdmissionBillingSummary? billing;

  /// Orders nested under `encounter` when the admission payload includes them.
  final List<MedicationOrderModel> encounterMedicationOrders;

  /// Raw location-change events when included on admission responses.
  final List<AdmissionWardHistoryEntry> wardHistory;

  /// Computed per-ward stay segments (from/to + duration) from the API.
  final List<WardStaySegment> wardStaySegments;

  bool get isActiveAdmission => status.isActiveAdmission;

  bool get isPendingBillingClearance => status.isPendingBillingClearance;

  /// Best display date for “admitted on” UIs.
  DateTime? get displayAdmissionInstant =>
      admissionDateTime ?? admissionDate ?? createdAt;

  factory AdmissionModel.fromJson(Map<String, dynamic> json) {
    String str(dynamic v) => (v != null) ? v.toString() : '';

    final patientRaw = json['patient'];
    final Map<String, dynamic> patientMap;
    if (patientRaw is Map) {
      patientMap = Map<String, dynamic>.from(patientRaw);
    } else {
      // PATCH/PUT responses often omit nested `patient` and only return `patientId`.
      final pid = str(json['patientId']);
      if (pid.isEmpty) {
        throw StateError(
          'Admission JSON missing `patient` map and `patientId`',
        );
      }
      patientMap = <String, dynamic>{
        'id': pid,
        'patientId': pid,
      };
    }

    final bedRaw = json['bed'];
    final bedMap = bedRaw is Map ? Map<String, dynamic>.from(bedRaw) : null;

    final wardEntityRaw = json['wardEntity'];
    final wardEntityMap = wardEntityRaw is Map
        ? Map<String, dynamic>.from(wardEntityRaw)
        : null;

    final encounterRaw = json['encounter'];
    final encounterMap = encounterRaw is Map
        ? Map<String, dynamic>.from(encounterRaw)
        : null;

    AttendingDoctorSummary? parseDoctorSummary(dynamic raw) {
      if (raw is Map) {
        return AttendingDoctorSummary.fromJson(
          Map<String, dynamic>.from(raw),
        );
      }
      return null;
    }

    final attendingDoctor = parseDoctorSummary(json['attendingDoctor']);
    final clinicallyDischargedBy =
        parseDoctorSummary(json['clinicallyDischargedBy']);
    final billingClearedBy = parseDoctorSummary(json['billingClearedBy']);
    final nursesClearedBy = parseDoctorSummary(json['nursesClearedBy']);

    AdmissionBillingSummary? billing;
    final billingRaw = json['billing'];
    if (billingRaw is Map) {
      billing = AdmissionBillingSummary.fromJson(
        Map<String, dynamic>.from(billingRaw),
      );
    }

    List<MedicationOrderModel> encounterMedicationOrders =
        const <MedicationOrderModel>[];
    if (encounterMap != null) {
      final mo = encounterMap['medicationOrders'];
      if (mo is List) {
        encounterMedicationOrders = mo
            .whereType<Map>()
            .map(
              (e) => MedicationOrderModel.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList();
      }
    }

    final encounterIdFromJson = json['encounterId']?.toString();
    final encounterIdNested = encounterMap?['id']?.toString();
    final encounterId =
        (encounterIdFromJson != null && encounterIdFromJson.isNotEmpty)
        ? encounterIdFromJson
        : encounterIdNested;

    final primaryDiagnosis = json['primaryDiagnosis']?.toString();
    final provisionalFromJson = json['provisionalDiagnosis']?.toString();
    final provisionalDiagnosis = provisionalFromJson ?? primaryDiagnosis;

    final vitalsList = json['patientVitals'];
    final patientVitals = vitalsList is List
        ? vitalsList
              .whereType<Map>()
              .map(
                (v) =>
                    PatientVitalsModel.fromJson(Map<String, dynamic>.from(v)),
              )
              .toList()
        : <PatientVitalsModel>[];

    DateTime? parseDt(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    final bedNumberFromNested = bedMap?['bedNumber']?.toString();

    final historyRaw = json['wardHistory'];
    final wardHistory = historyRaw is List
        ? historyRaw
              .whereType<Map>()
              .map(
                (e) => AdmissionWardHistoryEntry.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : <AdmissionWardHistoryEntry>[];

    final segmentsRaw = json['wardStaySegments'];
    final wardStaySegments = segmentsRaw is List
        ? segmentsRaw
              .whereType<Map>()
              .map(
                (e) => WardStaySegment.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : <WardStaySegment>[];

    return AdmissionModel(
      id: str(json['id']),
      patientId: str(json['patientId']),
      encounterId: encounterId,
      patient: Patient.fromJson(patientMap),
      patientVitals: patientVitals,
      admissionDate: parseDt(json['admissionDate']),
      dischargeDate: parseDt(json['dischargeDate']),
      admissionDateTime: parseDt(json['admissionDateTime']),
      dischargeDateTime: parseDt(json['dischargeDateTime']),
      room: json['room']?.toString(),
      reason: json['reason']?.toString(),
      admissionReason: json['admissionReason']?.toString(),
      admissionType: json['admissionType']?.toString(),
      ward: json['ward']?.toString(),
      wardId: json['wardId']?.toString(),
      bedId: json['bedId']?.toString() ?? bedMap?['id']?.toString(),
      bedPreference: bedNumberFromNested ?? json['bedPreference']?.toString(),
      primaryDiagnosis: primaryDiagnosis,
      provisionalDiagnosis: provisionalDiagnosis,
      expectedLOS: json['expectedLOS']?.toString(),
      isolationRequired: json['isolationRequired'] == true,
      specialInstructions: json['specialInstructions']?.toString(),
      status: (json['status']?.toString()) ?? 'Pending',
      attendingDoctorId: json['attendingDoctorId']?.toString(),
      admittedByDoctorId: json['admittedByDoctorId']?.toString(),
      createdById: json['createdById']?.toString(),
      updatedById: json['updatedById']?.toString(),
      createdByName: formatStaffName(
        json['createdBy'] is Map
            ? Map<String, dynamic>.from(json['createdBy'] as Map)
            : null,
      ),
      updatedByName: formatStaffName(
        json['updatedBy'] is Map
            ? Map<String, dynamic>.from(json['updatedBy'] as Map)
            : null,
      ),
      dischargeSummary: json['dischargeSummary']?.toString(),
      outcome: json['outcome']?.toString(),
      otherImportantNotes: json['otherImportantNotes']?.toString(),
      createdAt: parseDt(json['createdAt']),
      updatedAt: parseDt(json['updatedAt']),
      wardEntity: wardEntityMap,
      bed: bedMap,
      encounter: encounterMap,
      attendingDoctor: attendingDoctor,
      clinicallyDischargedBy: clinicallyDischargedBy,
      clinicallyDischargedAt: parseDt(json['clinicallyDischargedAt']),
      billingClearedAt: parseDt(json['billingClearedAt']),
      billingClearedBy: billingClearedBy,
      nursesClearedAt: parseDt(json['nursesClearedAt']),
      nursesClearedBy: nursesClearedBy,
      billing: billing,
      encounterMedicationOrders: encounterMedicationOrders,
      wardHistory: wardHistory,
      wardStaySegments: wardStaySegments,
    );
  }
}
