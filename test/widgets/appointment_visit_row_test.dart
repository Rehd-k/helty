import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/doctor/outpatient/appointment_visit_row.dart';
import 'package:helty/src/helper/app_timezone.dart';
import 'package:helty/src/models/appointment_model.dart';
import 'package:helty/src/models/encounter_model.dart';
import 'package:helty/src/models/waiting_patient_model.dart';

Appointment _appt(
  String stage, {
  Duration offset = Duration.zero,
  String? encounterId,
  String? room,
}) => Appointment.fromJson({
  'id': 'a1',
  'patientId': 'p1',
  'patient': {'firstName': 'Ada', 'surname': 'Obi', 'patientId': 'H-1'},
  'date': DateTime.now().add(offset).toUtc().toIso8601String(),
  'status': 'SCHEDULED',
  'visitStage': stage,
  'visitEncounterId': encounterId,
  if (room != null) 'consultingRoom': {'id': 'r1', 'name': room},
});

void main() {
  setUpAll(AppTimezone.initialize);

  test('actions follow the visit stage', () {
    expect(appointmentActions(_appt('SCHEDULED')), [
      AppointmentAction.sendForVitals,
      AppointmentAction.sendForEncounter,
    ]);
    for (final s in ['AWAITING_VITALS', 'IN_CONSULTING_ROOM']) {
      expect(appointmentActions(_appt(s)), [
        AppointmentAction.sendForEncounter,
      ]);
    }
    expect(appointmentActions(_appt('IN_CONSULTATION', encounterId: 'e1')), [
      AppointmentAction.openEncounter,
    ]);
    for (final s in ['PENDING', 'COMPLETED', 'NO_SHOW', 'CANCELLED']) {
      expect(appointmentActions(_appt(s)), isEmpty);
    }
    expect(
      appointmentActions(_appt('SCHEDULED', offset: const Duration(days: 2))),
      isEmpty,
    );
  });

  test('follow-up and visit appointments are kept apart', () {
    final enc = EncounterModel.fromJson({
      'id': 'e1',
      'patientId': 'p1',
      'doctorId': 'd1',
      'status': 'ONGOING',
      'startTime': '2026-12-30T08:00:00Z',
      'appointmentId': 'follow-up',
      'visitAppointment': {'id': 'visit', 'date': '2026-12-30T08:00:00Z'},
    });
    expect(enc.followUpAppointmentId, 'follow-up');
    expect(enc.appointmentId, 'visit');
  });

  test('queue rows carry the appointment', () {
    final row = WaitingPatientModel.fromJson({
      'id': 'i1',
      'appointment': {
        'id': 'a1',
        'date': '2026-12-30T08:00:00Z',
        'staff': {'firstName': 'Ben', 'lastName': 'Eze'},
      },
    });
    expect(row.appointment!.label, contains('Dr. Ben Eze'));
  });

  for (final compact in [false, true]) {
    testWidgets('row actions fire (compact: $compact)', (tester) async {
      tester.view.physicalSize = Size(compact ? 360 : 1000, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final fired = <AppointmentAction>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                if (!compact) const AppointmentTableHeader(),
                AppointmentVisitRow(
                  appointment: _appt('SCHEDULED'),
                  compact: compact,
                  onAction: fired.add,
                ),
                AppointmentVisitRow(
                  appointment: _appt('IN_CONSULTING_ROOM', room: 'Room 2'),
                  compact: compact,
                  onAction: fired.add,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('In Room 2'), findsOneWidget);
      expect(find.textContaining('Unassigned'), findsNWidgets(2));
      await tester.tap(find.text('Send for vitals'));
      await tester.tap(find.text('Send for encounter').first);
      expect(fired, [
        AppointmentAction.sendForVitals,
        AppointmentAction.sendForEncounter,
      ]);
    });
  }
}
