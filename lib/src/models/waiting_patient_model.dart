import '../helper/app_timezone.dart';
import '../helper/date.formatter.dart';
import '../paitients/patient_model.dart';
import 'consultation_credit_model.dart';
import 'consulting_room_model.dart';
import 'patient_vitals_model.dart';

/// Appointment that put this patient in the queue.
class QueuedAppointment {
  const QueuedAppointment({
    required this.id,
    required this.date,
    this.doctorName,
  });

  final String id;
  final DateTime date;
  final String? doctorName;

  static QueuedAppointment? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    final date = DateTime.tryParse(raw['date']?.toString() ?? '');
    if (date == null) return null;
    final staff = raw['staff'];
    final name = staff is Map
        ? '${staff['firstName'] ?? ''} ${staff['lastName'] ?? ''}'.trim()
        : '';
    return QueuedAppointment(
      id: raw['id']?.toString() ?? '',
      date: date,
      doctorName: name.isEmpty ? null : 'Dr. $name',
    );
  }

  String get label {
    final when = AppTimezone.isToday(date)
        ? DateFormatter.timeOnly(date)
        : DateFormatter.dateTime(date);
    return ['Appointment $when', ?doctorName].join(' • ');
  }
}

class WaitingPatientModel {
  const WaitingPatientModel({
    required this.id,
    required this.invoiceId,
    this.invoiceDisplayId,
    required this.patientId,
    required this.consultingRoomId,
    required this.createdAt,
    required this.updatedAt,
    this.patient,
    this.consultingRoom,
    this.consultationServices = const [],
    required this.status,
    this.patientVitals,
    this.seen = false,
    this.encounterId,
    this.appointment,
  });

  final QueuedAppointment? appointment;

  final String id;
  final String invoiceId;
  final String? invoiceDisplayId;
  final String patientId;
  final String consultingRoomId;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Optional expanded relations from the API
  final Patient? patient;
  final ConsultingRoomModel? consultingRoom;

  /// Latest vitals (nurses have already recorded); may be included in API response.
  final PatientVitalsModel? patientVitals;

  /// Paid consultation lines with optional visit-credit metadata.
  final List<ConsultationServiceLine> consultationServices;

  List<String> get consultationNames => consultationServices
      .map((s) => s.name)
      .where((n) => n.isNotEmpty)
      .toList();

  String? get consultationName =>
      consultationNames.isEmpty ? null : consultationNames.first;

  /// Line with the most visits remaining (for compact queue display).
  ConsultationServiceLine? get primaryConsultationCredit {
    if (consultationServices.isEmpty) return null;
    ConsultationServiceLine? best;
    for (final line in consultationServices) {
      if (!line.hasCreditMetadata) continue;
      if (best == null || line.visitsRemaining > best.visitsRemaining) {
        best = line;
      }
    }
    return best ?? consultationServices.first;
  }

  final String status;
  final bool seen;

  /// Set when the API includes an open encounter (`encounter.id` or `encounterId`).
  final String? encounterId;

  factory WaitingPatientModel.fromJson(Map<String, dynamic> json) {
    String str(dynamic v) => (v != null) ? v.toString() : '';

    DateTime parseDate(dynamic value) {
      if (value is String) {
        return DateTime.tryParse(value) ?? DateTime.now();
      }
      if (value is DateTime) return value;
      return DateTime.now();
    }

    final patientJson = json['patient'] is Map<String, dynamic>
        ? json['patient'] as Map<String, dynamic>
        : null;
    final roomJson = json['consultingRoom'] is Map<String, dynamic>
        ? json['consultingRoom'] as Map<String, dynamic>
        : null;
    final vitalsJson = json['vitals'] ?? json['patientVitals'];
    PatientVitalsModel? patientVitals;
    if (vitalsJson is Map<String, dynamic>) {
      try {
        patientVitals = PatientVitalsModel.fromJson(vitalsJson);
      } catch (_) {
        patientVitals = null;
      }
    }

    Patient? patient;
    if (patientJson != null) {
      try {
        patient = Patient.fromJson(patientJson);
      } catch (_) {
        patient = null;
      }
    }

    ConsultingRoomModel? consultingRoom;
    if (roomJson != null) {
      try {
        consultingRoom = ConsultingRoomModel.fromJson(roomJson);
      } catch (_) {
        consultingRoom = null;
      }
    }

    final servicesRaw = json['consultationServices'];
    final consultationServices = <ConsultationServiceLine>[];
    if (servicesRaw is List) {
      for (final e in servicesRaw) {
        if (e is Map) {
          final line = ConsultationServiceLine.fromJson(
            Map<String, dynamic>.from(e),
          );
          if (line.name.isNotEmpty) consultationServices.add(line);
        }
      }
    }
    if (consultationServices.isEmpty) {
      final service = json['service'];
      if (service is Map<String, dynamic> && service['name'] != null) {
        consultationServices.add(
          ConsultationServiceLine(name: service['name'].toString().trim()),
        );
      }
    }
    if (consultationServices.isEmpty) {
      final items = json['invoiceItems'];
      if (items is List) {
        for (final e in items) {
          if (e is! Map) continue;
          final map = Map<String, dynamic>.from(e);
          final nested = map['service'];
          if ((map['name'] == null || map['name'].toString().trim().isEmpty) &&
              nested is Map &&
              nested['name'] != null) {
            map['name'] = nested['name'];
          }
          final line = ConsultationServiceLine.fromJson(map);
          if (line.name.isNotEmpty) consultationServices.add(line);
        }
      }
    }

    final roomMap = json['consultingRoom'];
    final status = (roomMap is Map<String, dynamic> && roomMap['name'] != null)
        ? roomMap['name'].toString()
        : 'Waiting';

    String? encounterId;
    final encounterRaw = json['encounter'];
    if (encounterRaw is Map) {
      final id = encounterRaw['id']?.toString().trim() ?? '';
      if (id.isNotEmpty) encounterId = id;
    }
    if (encounterId == null) {
      final rawId = json['encounterId']?.toString().trim() ?? '';
      if (rawId.isNotEmpty) encounterId = rawId;
    }

    return WaitingPatientModel(
      id: str(json['id']),
      invoiceId: str(json['invoiceId']).isNotEmpty
          ? str(json['invoiceId'])
          : str(json['id']),
      invoiceDisplayId: str(json['invoiceID']).isNotEmpty
          ? str(json['invoiceID'])
          : null,
      patientId: str(json['patientId']),
      consultingRoomId: str(json['consultingRoomId']),
      createdAt: parseDate(json['createdAt']),
      updatedAt: parseDate(json['updatedAt']),
      patient: patient,
      consultingRoom: consultingRoom,
      consultationServices: consultationServices,
      status: status,
      patientVitals: patientVitals,
      seen: json['seen'] == true || json['encounter'] != null,
      encounterId: encounterId,
      appointment: QueuedAppointment.tryParse(json['appointment']),
    );
  }

  /// Minimal body when creating a waiting-patient entry.
  Map<String, dynamic> toJson() => {
    'id': id,
    'invoiceId': invoiceId,
    if (invoiceDisplayId != null) 'invoiceID': invoiceDisplayId,
    'patientId': patientId,
    'consultingRoomId': consultingRoomId,
  };
}
