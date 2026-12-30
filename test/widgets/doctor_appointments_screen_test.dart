import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/doctor/outpatient/doctor_outpatient_list_screen.dart';
import 'package:helty/src/helper/app_timezone.dart';
import 'package:helty/src/helper/date.formatter.dart';
import 'package:helty/src/helper/theme.dart';
import 'package:helty/src/models/staff_model.dart';
import 'package:helty/src/providers/auth_provider.dart';
import 'package:helty/src/repositories/auth_repository.dart';
import 'package:helty/src/services/api_service.dart';
import 'package:table_calendar/table_calendar.dart';

class _Repo extends Fake implements AuthRepository {}

class _Auth extends AuthNotifier {
  _Auth(AccountType type) : super(_Repo()) {
    state = AuthState(
      staff: Staff(
        id: 'doc-1',
        staffId: 'ST-1',
        firstName: 'Ben',
        lastName: 'Eze',
        staffRole: 'CONSULTANT',
        accountType: type,
      ),
    );
  }
}

void main() {
  final requests = <RequestOptions>[];
  var stage = 'SCHEDULED';
  var empty = false;
  var noCredit = false;

  Map<String, dynamic> appt() => {
    'id': 'a1',
    'patientId': 'p1',
    'patient': {'firstName': 'Ada', 'surname': 'Obi'},
    'date': DateTime.now().toUtc().toIso8601String(),
    'status': 'SCHEDULED',
    'visitStage': stage,
  };

  setUpAll(() async {
    await AppTimezone.initialize();
    ApiService().dio.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            requests.add(o);
            void ok(Object data) => h.resolve(
              Response(requestOptions: o, statusCode: 200, data: data),
            );
            void fail() => h.reject(
              DioException(
                requestOptions: o,
                response: Response(
                  requestOptions: o,
                  statusCode: 400,
                  data: {'message': 'Pay at billing.'},
                ),
              ),
            );
            switch (o.path) {
              case '/appointments':
                ok({
                  'appointments': empty ? [] : [appt()],
                  'total': empty ? 0 : 1,
                });
              case '/appointments/calendar-counts':
                ok({'counts': []});
              case '/appointments/a1/send-for-vitals':
                if (noCredit) return fail();
                stage = 'AWAITING_VITALS';
                ok(appt());
              case '/encounters/outpatient/start':
                fail();
              default:
                ok({'invoices': []});
            }
          },
        ),
      );
  });

  setUp(() {
    requests.clear();
    stage = 'SCHEDULED';
    empty = false;
    noCredit = false;
  });

  Map<String, dynamic> last(String path) =>
      requests.lastWhere((r) => r.path == path).queryParameters;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester t,
    Size size, {
    AccountType type = AccountType.physician,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith((ref) => _Auth(type))],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: DoctorOutpatientListScreen()),
        ),
      ),
    );
    await settle(t);
  }

  testWidgets('list and calendar share filters; vitals flow works', (t) async {
    await open(t, const Size(1500, 900));
    expect(last('/appointments')['staffId'], 'doc-1');
    expect(last('/appointments/calendar-counts')['staffId'], 'doc-1');

    await t.tap(find.text('Show all'));
    await settle(t);
    expect(last('/appointments')['staffId'], isNull);
    expect(last('/appointments/calendar-counts')['staffId'], isNull);

    await t.tap(find.text('Send for vitals'));
    await settle(t);
    expect(find.text('Awaiting vitals'), findsOneWidget);
    expect(find.text('Send for vitals'), findsNothing);

    await t.tap(find.text('Send for encounter'));
    await settle(t);
    await t.tap(find.text('Open'));
    await settle(t);
    final start = requests.lastWhere(
      (r) => r.path == '/encounters/outpatient/start',
    );
    expect((start.data as Map)['appointmentId'], 'a1');
    expect(find.text('Pay at billing.'), findsOneWidget);
    await t.tap(find.text('OK'));
    await settle(t);

    final now = AppTimezone.now();
    final day = now.day == 15 ? 16 : 15;
    await t.tap(
      find
          .descendant(
            of: find.byType(TableCalendar),
            matching: find.text('$day'),
          )
          .first,
    );
    await settle(t);
    final expected = AppTimezone.dateTime(now.year, now.month, day);
    expect(
      last('/appointments')['fromDate'],
      AppTimezone.toBackendIso(expected),
    );
    expect(find.text('From ${DateFormatter.shortDate(expected)}'), findsOne);
    expect(find.text('To ${DateFormatter.shortDate(expected)}'), findsOne);
  });

  testWidgets('missing credit is explained', (t) async {
    noCredit = true;
    await open(t, const Size(390, 800));
    await t.tap(find.text('Send for vitals'));
    await settle(t);
    expect(find.text('Pay at billing.'), findsOneWidget);
  });

  testWidgets('admins see all appointments and the empty state', (t) async {
    empty = true;
    await open(t, const Size(900, 700), type: AccountType.super_admin);
    expect(last('/appointments')['staffId'], isNull);
    expect(find.text('Show all'), findsNothing);
    expect(find.text('No appointments on this day.'), findsOneWidget);
    await t.tap(find.byTooltip('Calendar'));
    await settle(t);
    expect(find.byType(TableCalendar), findsOneWidget);
  });
}
