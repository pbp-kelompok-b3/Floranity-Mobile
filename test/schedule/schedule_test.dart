import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/schedule/schedule_api.dart';
import 'package:floranity_mobile/schedule/schedule_page.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/schedule/schedule_location.dart';
import 'package:floranity_mobile/schedule/widgets/schedule_calendar.dart';

import '../koleksi/koleksi_test_fixtures.dart' show mockProfileJson;

Map<String, dynamic> entry({
  int id = 1,
  String status = 'planned',
  String date = '2026-12-09',
}) => {
  'id': id,
  'plant': 2,
  'plant_name': 'Monstera',
  'plant_species': 'Monstera deliciosa',
  'scheduled_for': date,
  'status': status,
  'recommendation': 'Periksa kelembapan tanah.',
  'rainfall_mm': 1,
  'temperature_max_c': null,
};
http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);
Object groups(List<Map<String, dynamic>> entries) => {
  'groups': [
    {'date': '2026-12-09', 'entries': entries},
  ],
};
ScheduleApi api(Future<http.Response> Function(http.Request) handler) =>
    ScheduleApi(
      DjangoSession(
        baseUrl: 'https://example.test',
        client: MockClient(handler),
      ),
    );

class FakeApi extends ScheduleApi {
  FakeApi() : super(DjangoSession(baseUrl: 'https://example.test'));
  List<ScheduleEntry> entries = [ScheduleEntry.fromJson(entry())];
  final actions = <String>[];
  int loads = 0;
  bool fail = false;
  Completer<void>? pending;
  @override
  Future<List<ScheduleEntry>> load({
    int days = 7,
    String status = 'all',
  }) async {
    loads++;
    await pending?.future;
    if (fail) throw const ScheduleException('Server tidak tersedia.');
    return entries;
  }

  @override
  Future<String> synchronize(
    String city, {
    double? latitude,
    double? longitude,
  }) async {
    actions.add(
      latitude == null ? 'sync:$city' : 'location:$latitude,$longitude',
    );
    return 'Jadwal disinkronkan.';
  }

  @override
  Future<({int updated, int future})> apply(
    String action,
    List<int> ids,
  ) async {
    actions.add(action);
    entries = entries
        .map(
          (e) => ScheduleEntry.fromJson(
            // Keep unrelated entries and dates intact, like the real endpoint.
            !ids.contains(e.id)
                ? {
                    ...entry(id: e.id, status: e.status.name),
                    'scheduled_for': e.date.toIso8601String().substring(0, 10),
                  }
                : entry(
                    id: e.id,
                    date: e.date.toIso8601String().substring(0, 10),
                    status: action == 'dismiss'
                        ? 'dismissed'
                        : action == 'restore'
                        ? 'planned'
                        : 'completed',
                  ),
          ),
        )
        .toList();
    return (updated: ids.length, future: 0);
  }
}

class FakeLocation extends ScheduleLocation {
  bool denied = false;
  final requests = <bool>[];
  Completer<void>? pending;
  @override
  Future<ScheduleCoordinates> current({bool requestPermission = false}) async {
    requests.add(requestPermission);
    await pending?.future;
    if (denied) throw const ScheduleException('Izin lokasi ditolak.');
    return (latitude: -6.4, longitude: 106.8);
  }
}

Future<void> pump(
  WidgetTester tester,
  FakeApi api, {
  bool active = true,
  VoidCallback? collection,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ScheduleView(
          api: api,
          active: active,
          now: () => DateTime(2026, 12, 9),
          onOpenCollection: collection ?? () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // Most tests exercise filters/actions; the actual page starts with them collapsed.
  if (find.byKey(const ValueKey('schedule-search')).evaluate().isEmpty) {
    await tap(tester, 'Filter dan tindakan');
  }
}

Future<void> tap(WidgetTester tester, String label) async {
  // Text entry can schedule a later caret reveal/scroll. Drain it before
  // positioning the tap target, then settle the scroll before hit testing.
  await tester.pumpAndSettle();
  final finder = find.text(label).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
    'shared session loads schedule and logout clears private entries',
    (tester) async {
      final account = AccountController(
        AccountApi(
          DjangoSession(
            baseUrl: 'https://example.test',
            client: MockClient((request) async {
              if (request.url.path == '/api/v1/akun/me/') {
                return json(mockProfileJson());
              }
              if (request.url.path == '/api/v1/schedule/') {
                return json(groups([entry()]));
              }
              throw StateError('Unexpected request ${request.url}');
            }),
          ),
        ),
      );
      addTearDown(account.dispose);
      await account.refreshProfile();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: account,
          child: MaterialApp(
            home: Scaffold(
              body: SchedulePage(
                onOpenAccount: () {},
                onOpenCollection: () {},
                now: () => DateTime(2026, 12, 9),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Monstera'), findsOneWidget);
      account.clearSession();
      await tester.pumpAndSettle();
      expect(find.text('Monstera'), findsNothing);
      expect(
        find.text('Masuk untuk melihat jadwal penyiraman.'),
        findsOneWidget,
      );
    },
  );
  test('models parse nullable weather and enforce due date/status', () {
    final e = ScheduleEntry.fromJson(entry());
    expect(e.rainfall, 1.0);
    expect(e.temperature, isNull);
    expect(e.canComplete(DateTime(2026, 12, 8)), isFalse);
    expect(e.canComplete(DateTime(2026, 12, 9, 12)), isTrue);
    for (final status in ['completed', 'dismissed']) {
      expect(
        ScheduleEntry.fromJson(entry(status: status))
            .canComplete(DateTime(2026, 12, 10)),
        isFalse,
      );
    }
  });
  test('parses DRF decimal strings', () {
    final e = ScheduleEntry.fromJson({
      ...entry(),
      'rainfall_mm': '12.50',
      'temperature_max_c': '30.25',
    });
    expect(e.rainfall, 12.5);
    expect(e.temperature, 30.25);
  });
  test('GET uses schedule endpoint with filters and sorts entries', () async {
    final service = api((request) async {
      expect(request.url.path, '/api/v1/schedule/');
      expect(request.url.queryParameters, {'days': '3', 'status': 'all'});
      return json(groups([entry(id: 2, date: '2026-12-10'), entry()]));
    });
    expect((await service.load(days: 3)).map((e) => e.id), [1, 2]);
  });
  for (final code in [401, 403, 429, 500]) {
    test('HTTP $code produces recoverable error', () async {
      final service = api((_) async => json({'detail': 'Server error'}, code));
      await expectLater(service.load(), throwsA(isA<ScheduleException>()));
    });
  }
  test('malformed payload and HTML errors are handled', () async {
    for (final response in [
      json({'groups': 'bad'}),
      http.Response('<html>', 502),
    ]) {
      await expectLater(
        api((_) async => response).load(),
        throwsA(isA<ScheduleException>()),
      );
    }
  });
  test('mutations share CSRF and send JSON with deduplicated IDs', () async {
    final service = api((request) async {
      if (request.url.path.endsWith('csrf/')) {
        return json({'csrfToken': 'token'});
      }
      expect(request.headers['X-CSRFToken'], 'token');
      expect(jsonDecode(request.body), {
        'action': 'dismiss',
        'schedule_ids': [1],
      });
      return json({'updated_count': 1, 'future_count': 0});
    });
    expect((await service.apply('dismiss', [1, 1])).updated, 1);
  });
  test(
    'city validation, invalid actions and selection limits avoid requests',
    () async {
      final service = api((_) async => throw StateError('Unexpected request'));
      for (final city in ['', 'a' * 101, 'bad\ncity']) {
        await expectLater(
          service.synchronize(city),
          throwsA(isA<ScheduleException>()),
        );
      }
      for (final ids in [
        <int>[],
        [0],
        List.filled(101, 1),
      ]) {
        await expectLater(
          service.apply('complete', ids),
          throwsA(isA<ScheduleException>()),
        );
      }
      await expectLater(
        service.apply('delete', [1]),
        throwsA(isA<ScheduleException>()),
      );
    },
  );
  test('synchronization trims city and returns weather feedback', () async {
    final service = api((request) async {
      if (request.url.path.endsWith('csrf/')) {
        return json({'csrfToken': 'token'});
      }
      expect(jsonDecode(request.body), {'city': 'Depok'});
      return json({
        'schedule_count': 3,
        'weather_message': 'Prakiraan tersedia.',
      });
    });
    expect(await service.synchronize(' Depok '), contains('3 jadwal'));
  });
  test('old API cannot access a new session', () async {
    final service = api((_) async => throw StateError('Unexpected request'));
    service.session.clear();
    await expectLater(service.load(), throwsA(isA<ScheduleException>()));
  });
  test(
    'coordinate synchronization sends numeric coordinates without a city',
    () async {
      final service = api((request) async {
        if (request.url.path.endsWith('csrf/')) {
          return json({'csrfToken': 'token'});
        }
        expect(jsonDecode(request.body), {
          'city': '',
          'latitude': -6.4,
          'longitude': 106.8,
        });
        return json({'schedule_count': 2, 'weather_message': 'Lokasi saya'});
      });
      await service.synchronize('', latitude: -6.4, longitude: 106.8);
    },
  );
  test('invalid and incomplete coordinates never reach the server', () async {
    final service = api((_) async => throw StateError('Unexpected request'));
    for (final pair in [(91.0, 0.0), (0.0, 181.0), (double.nan, 0.0)]) {
      await expectLater(
        service.synchronize('', latitude: pair.$1, longitude: pair.$2),
        throwsA(isA<ScheduleException>()),
      );
    }
    await expectLater(
      service.synchronize('Depok', latitude: -6.4),
      throwsA(isA<ScheduleException>()),
    );
  });
  testWidgets('location opt-in syncs immediately and can be disabled', (
    tester,
  ) async {
    final service = FakeApi();
    final location = FakeLocation();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScheduleView(
            api: service,
            location: location,
            now: () => DateTime(2026, 12, 9),
            preferenceKey: 'test.auto',
            onOpenCollection: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(location.requests, isEmpty);
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.pump();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(location.requests, [true]);
    expect(service.actions, ['location:-6.4,106.8']);
    expect(
      (await SharedPreferences.getInstance()).getBool('test.auto'),
      isTrue,
    );
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.pump();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getBool('test.auto'),
      isFalse,
    );
  });
  testWidgets('denied location keeps manual sync available', (tester) async {
    final service = FakeApi();
    final location = FakeLocation()..denied = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScheduleView(
            api: service,
            location: location,
            now: () => DateTime(2026, 12, 9),
            onOpenCollection: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.pump();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text('Izin lokasi ditolak.'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    expect(service.actions, isEmpty);
    await tap(tester, 'Gunakan kota manual');
    expect(find.text('Sinkronkan jadwal'), findsOneWidget);
  });
  testWidgets(
    'saved opt-in auto syncs without prompting and respects cooldown',
    (tester) async {
      SharedPreferences.setMockInitialValues({'test.auto': true});
      final service = FakeApi();
      final location = FakeLocation();
      var now = DateTime(2026, 12, 9);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScheduleView(
              api: service,
              location: location,
              now: () => now,
              preferenceKey: 'test.auto',
              onOpenCollection: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(location.requests, [false]);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(location.requests, [false]);
      now = now.add(const Duration(minutes: 16));
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(location.requests, [false, false]);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      now = now.add(const Duration(minutes: 20));
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(location.requests, [false, false]);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(location.requests, [false, false, false]);
    },
  );
  testWidgets('loads only when active and refreshes on return', (tester) async {
    final service = FakeApi();
    await pump(tester, service, active: false);
    expect(service.loads, 0);
    await pump(tester, service);
    expect(service.loads, 1);
    await pump(tester, service, active: false);
    await pump(tester, service);
    expect(service.loads, 2);
  });
  testWidgets('retry forces a failed location sync despite the cooldown', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'test.auto': true});
    final service = FakeApi();
    final location = FakeLocation()..denied = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScheduleView(
            api: service,
            location: location,
            preferenceKey: 'test.auto',
            now: () => DateTime(2026, 12, 9),
            onOpenCollection: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(location.requests, [false]);
    location.denied = false;
    await tap(tester, 'Coba lagi');
    expect(location.requests, [false, false]);
    expect(service.actions, ['location:-6.4,106.8']);
  });
  testWidgets('a location fix arriving in the background does not sync', (
    tester,
  ) async {
    final service = FakeApi();
    final location = FakeLocation()..pending = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScheduleView(
            api: service,
            location: location,
            now: () => DateTime(2026, 12, 9),
            onOpenCollection: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.pump();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    location.pending!.complete();
    await tester.pumpAndSettle();
    expect(service.actions, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  });
  testWidgets('completion confirmation can cancel and submit', (tester) async {
    final service = FakeApi();
    await pump(tester, service);
    await tap(tester, 'Sudah disiram');
    await tap(tester, 'Batal');
    expect(service.actions, isEmpty);
    await tap(tester, 'Sudah disiram');
    await tap(tester, 'Ya, sudah disiram');
    expect(service.actions, ['complete']);
    expect(find.text('1 jadwal diperbarui.'), findsOneWidget);
  });
  testWidgets('future tasks cannot be completed', (tester) async {
    final service = FakeApi()
      ..entries = [ScheduleEntry.fromJson(entry(date: '2026-12-10'))];
    await pump(tester, service);
    final futureDay = find.byKey(
      ValueKey('schedule-day-${DateTime(2026, 12, 10).toIso8601String()}'),
    );
    await tester.ensureVisible(futureDay);
    await tester.pump();
    await tester.tap(futureDay);
    await tester.pumpAndSettle();
    expect(find.text('Sudah disiram'), findsNothing);
    expect(find.text('Monstera'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('archive can be undone', (tester) async {
    final service = FakeApi();
    await pump(tester, service);
    final select = find.textContaining('Pilih semua yang terlihat');
    await tester.ensureVisible(select);
    await tester.pump();
    await tester.tap(select);
    await tester.pumpAndSettle();
    await tap(tester, 'Arsipkan');
    expect(service.actions, ['dismiss']);
    await tap(tester, 'Urungkan');
    expect(service.actions, ['dismiss', 'restore']);
  });
  testWidgets('archive undo waits for reload before accepting input', (
    tester,
  ) async {
    final service = FakeApi();
    await pump(tester, service);
    final select = find.textContaining('Pilih semua yang terlihat');
    await tester.ensureVisible(select);
    await tester.pump();
    await tester.tap(select);
    await tester.pumpAndSettle();
    service.pending = Completer<void>();
    await tester.ensureVisible(find.text('Arsipkan'));
    await tester.pump();
    await tester.tap(find.text('Arsipkan'));
    await tester.pump();
    expect(service.actions, ['dismiss']);
    expect(find.text('Urungkan'), findsNothing);
    service.pending!.complete();
    await tester.pumpAndSettle();
    await tap(tester, 'Urungkan');
    expect(service.actions, ['dismiss', 'restore']);
  });
  testWidgets('empty city validation and successful synchronization', (
    tester,
  ) async {
    final service = FakeApi();
    await pump(tester, service);
    await tap(tester, 'Gunakan kota manual');
    await tap(tester, 'Sinkronkan jadwal');
    expect(find.text('Masukkan kota terlebih dahulu.'), findsOneWidget);
    expect(service.actions, isEmpty);
    await tester.enterText(
      find.byKey(const ValueKey('schedule-city')),
      'Jakarta',
    );
    await tester.pumpAndSettle();
    expect(find.text('Masukkan kota terlebih dahulu.'), findsNothing);
    final submit = find.byKey(const ValueKey('schedule-sync'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    expect(submit.hitTestable(), findsOneWidget);
    await tester.tap(submit.hitTestable());
    await tester.pumpAndSettle();
    expect(service.actions, ['sync:Jakarta']);
    expect(find.text('Jadwal disinkronkan.'), findsOneWidget);
  });
  testWidgets('city synchronization also submits with keyboard Done', (
    tester,
  ) async {
    final service = FakeApi();
    await pump(tester, service);
    await tap(tester, 'Gunakan kota manual');
    final city = find.byKey(const ValueKey('schedule-city'));
    await tester.ensureVisible(city);
    await tester.pumpAndSettle();
    await tester.enterText(city, 'Depok');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(service.actions, ['sync:Depok']);
    expect(find.text('Jadwal disinkronkan.'), findsOneWidget);
  });
  testWidgets('search and empty state collection shortcut', (tester) async {
    var opened = false;
    final service = FakeApi();
    await pump(tester, service, collection: () => opened = true);
    await tester.ensureVisible(find.byKey(const ValueKey('schedule-search')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('schedule-search')),
      'Tidak ada',
    );
    await tester.pumpAndSettle();
    await tap(tester, 'Buka koleksi');
    expect(opened, isTrue);
  });
  testWidgets('failed load can retry', (tester) async {
    final service = FakeApi()..fail = true;
    await pump(tester, service);
    expect(find.text('Server tidak tersedia.'), findsOneWidget);
    service.fail = false;
    await tap(tester, 'Coba lagi');
    expect(service.loads, 2);
  });
  testWidgets('status filter and reset keep controls and results consistent', (
    tester,
  ) async {
    final service = FakeApi()
      ..entries = [
        ScheduleEntry.fromJson(entry()),
        ScheduleEntry.fromJson(entry(id: 2, status: 'dismissed')),
      ];
    await pump(tester, service);
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.pump();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diarsipkan').last);
    await tester.pumpAndSettle();
    expect(find.text('Pulihkan jadwal'), findsOneWidget);
    await tap(tester, 'Atur ulang filter');
    expect(find.text('Pulihkan jadwal'), findsNothing);
    expect(find.text('Aktif dan selesai'), findsOneWidget);
  });
  testWidgets('calendar selection is disabled while loading', (tester) async {
    final service = FakeApi();
    await pump(tester, service);
    service.pending = Completer<void>();
    tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(service.loads, 2);
    expect(
      tester.widget<ScheduleCalendar>(find.byType(ScheduleCalendar)).enabled,
      isFalse,
    );
    service.pending!.complete();
    await tester.pumpAndSettle();
    expect(service.loads, 2);
  });
  testWidgets('narrow screen and large text do not overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
          child: Scaffold(
            body: ScheduleView(api: FakeApi(), onOpenCollection: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('disposing during a request causes no setState error', (
    tester,
  ) async {
    final service = FakeApi()..pending = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: ScheduleView(api: service, onOpenCollection: () {}),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    service.pending!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
