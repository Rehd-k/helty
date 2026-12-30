import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/models/service_model.dart';
import 'package:helty/src/services/service_service.dart';
import 'package:helty/src/services/widgets/searchable_service_selector.dart';

ServiceModel _svc(String name) =>
    ServiceModel(id: name, name: name, serviceId: name, cost: 0);

class _FakeServices extends Fake implements ServiceService {
  final calls = <({String? query, String? categoryId, int skip})>[];
  Future<List<ServiceModel>> Function(String? query, int skip) handler =
      (_, _) async => [];

  @override
  Future<List<ServiceModel>> fetchServices({
    String? query,
    String? categoryId,
    String? departmentId,
    int skip = 0,
    int take = 10,
    String? hmoId,
  }) {
    calls.add((query: query, categoryId: categoryId, skip: skip));
    return handler(query, skip);
  }
}

Widget _host(ServiceService s, {String? categoryId}) => MaterialApp(
  home: Scaffold(
    body: SearchableServiceSelector(
      serviceService: s,
      selectedService: null,
      categoryId: categoryId,
      loadOnOpen: true,
      onServiceSelected: (_) {},
      onClear: () {},
    ),
  ),
);

void main() {
  testWidgets('loads on open, pages, and filters by category', (t) async {
    final s = _FakeServices()
      ..handler = (_, skip) async =>
          skip == 0 ? List.generate(10, (i) => _svc('S$i')) : [_svc('Last')];
    await t.pumpWidget(_host(s));
    await t.pump();
    expect(find.text('S0'), findsOneWidget);

    await t.scrollUntilVisible(
      find.text('Load more'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(find.text('Load more'));
    await t.pump();
    expect(s.calls.last.skip, 10);
    expect(find.text('Load more'), findsNothing);

    await t.pumpWidget(_host(s, categoryId: 'c1'));
    await t.pump();
    expect(s.calls.last.categoryId, 'c1');
  });

  testWidgets('shows empty and error states', (t) async {
    final s = _FakeServices();
    await t.pumpWidget(_host(s));
    await t.pump();
    expect(find.text('No services found'), findsOneWidget);

    s.handler = (_, _) async => throw Exception('Server unavailable');
    await t.enterText(find.byType(TextField), 'x');
    await t.pump();
    expect(find.text('Server unavailable'), findsOneWidget);

    s.handler = (_, _) async => [_svc('Appendicectomy')];
    await t.tap(find.text('Retry'));
    await t.pump();
    expect(find.text('Appendicectomy'), findsOneWidget);
  });

  testWidgets('ignores stale responses', (t) async {
    final slow = Completer<List<ServiceModel>>();
    final s = _FakeServices()
      ..handler = (q, _) =>
          q == null ? slow.future : Future.value([_svc('Fresh')]);
    await t.pumpWidget(_host(s));
    await t.enterText(find.byType(TextField), 'f');
    await t.pump();
    slow.complete([_svc('Stale')]);
    await t.pump();
    expect(find.text('Fresh'), findsOneWidget);
    expect(find.text('Stale'), findsNothing);
  });
}
