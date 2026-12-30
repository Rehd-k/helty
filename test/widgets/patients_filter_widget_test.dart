import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/widgets/filter.patients.dart';

Widget _pumpFilter({
  required Future<void> Function(
    String query,
    String category,
    DateTime? from,
    DateTime? to,
  )
  onFilterChanged,
  Size size = const Size(1280, 800),
}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(
        body: PatientsFilterWidget(
          searchCategories: const [
            {'name': 'fullName', 'value': 'Patient Name'},
            {'name': 'patientId', 'value': 'Patient ID'},
          ],
          dateFilter: false,
          doRefresh: () {},
          onFilterChanged: onFilterChanged,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('typing notifies immediately and shows a spinner while loading', (
    tester,
  ) async {
    var notifies = 0;
    final pending = <Completer<void>>[];
    await tester.pumpWidget(
      _pumpFilter(
        onFilterChanged: (_, _, _, _) async {
          notifies++;
          final gate = Completer<void>();
          pending.add(gate);
          await gate.future;
        },
      ),
    );
    await tester.pump();
    final afterInit = notifies;
    expect(afterInit, greaterThan(0));
    for (final gate in pending) {
      if (!gate.isCompleted) gate.complete();
    }
    await tester.pump();

    pending.clear();
    await tester.enterText(find.byType(TextField), 'Ada');
    await tester.pump();
    expect(notifies, greaterThan(afterInit));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    for (final gate in pending) {
      if (!gate.isCompleted) gate.complete();
    }
    await tester.pump();
  });

  testWidgets('Enter notifies immediately', (tester) async {
    var notifies = 0;
    await tester.pumpWidget(
      _pumpFilter(
        onFilterChanged: (_, _, _, _) async {
          notifies++;
        },
      ),
    );
    await tester.pump();
    final afterInit = notifies;

    await tester.enterText(find.byType(TextField), 'Ada');
    await tester.pump();
    expect(notifies, greaterThan(afterInit));
    final afterTyping = notifies;

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(notifies, afterTyping + 1);
  });

  testWidgets('Clear notifies immediately', (tester) async {
    var notifies = 0;
    await tester.pumpWidget(
      _pumpFilter(
        onFilterChanged: (_, _, _, _) async {
          notifies++;
        },
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Ada');
    await tester.pump();
    final afterTyping = notifies;

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(notifies, afterTyping + 1);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('search field does not overflow at 360, 768, and 1280', (
    tester,
  ) async {
    FlutterError.onError = (details) {
      if (details.toString().contains('OVERFLOWING') ||
          details.toString().contains('RenderFlex overflowed')) {
        fail(details.toString());
      }
    };

    for (final width in [360.0, 768.0, 1280.0]) {
      await tester.pumpWidget(
        _pumpFilter(
          size: Size(width, 800),
          onFilterChanged: (_, _, _, _) async {},
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
