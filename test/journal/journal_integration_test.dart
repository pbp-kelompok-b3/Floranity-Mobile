import 'dart:convert';

import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/akun_page.dart';
import 'package:floranity_mobile/akun/screens/auth_screen.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../koleksi/koleksi_test_fixtures.dart' show mockProfileJson;

void main() {
  testWidgets(
    'Standalone journal opens the Account page with the app account',
    (tester) async {
      final account = _account((request) {
        fail('The journal requested data before sign-in: ${request.url}');
      });
      addTearDown(account.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: account,
          child: const MaterialApp(home: Scaffold(body: JournalPage())),
        ),
      );
      expect(find.byType(AuthScreen), findsNothing);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.byType(AkunPage), findsOneWidget);
      expect(
        tester.widget<AuthScreen>(find.byType(AuthScreen)).account,
        account,
      );
    },
  );

  testWidgets('Existing notes load when collection is unavailable', (
    tester,
  ) async {
    var collectionAvailable = false;
    final account = _account((request) {
      return switch (request.url.path) {
        '/api/v1/journal/choices/' => _json({
          'activities': [
            {'value': 'watering', 'label': 'Penyiraman'},
          ],
        }),
        '/api/v1/koleksi/' =>
          collectionAvailable
              ? _json([])
              : _json({'detail': 'Koleksi sedang tidak tersedia.'}, 503),
        '/api/v1/journal/' => _json([_entry]),
        _ => throw StateError('Unexpected request: ${request.url}'),
      };
    });
    addTearDown(account.dispose);
    await account.refreshProfile();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: JournalPage(account: account)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Monstera koleksi'), findsOneWidget);
    expect(find.text('Tambah catatan'), findsNothing);

    collectionAvailable = true;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Monstera koleksi'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    expect(find.text('Tambah catatan'), findsOneWidget);
  });

  testWidgets(
    'Scoped creation uses collection identity and refreshes the journal',
    (tester) async {
      tester.view.physicalSize = const Size(560, 1024);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Map<String, dynamic>? saved;
      final queries = <Map<String, String>>[];
      var collectionRequests = 0;
      var changes = 0;
      final account = _account((request) {
        switch (request.url.path) {
          case '/api/v1/koleksi/':
            collectionRequests++;
            return _json([
              {
                'id': 7,
                'nama_panggilan': 'Monstera koleksi',
                'nama_ilmiah': 'Monstera deliciosa',
              },
            ]);
          case '/api/v1/journal/choices/':
            return _json({
              'activities': [
                {'value': 'watering', 'label': 'Penyiraman'},
              ],
              'health_statuses': [
                {'value': 'unknown', 'label': 'Tidak diketahui'},
              ],
            });
          case '/api/v1/journal/':
            if (request.method == 'POST') {
              saved = jsonDecode(request.body) as Map<String, dynamic>;
              return _json(_entry, 201);
            }
            queries.add(request.url.queryParameters);
            return _json(saved == null ? [] : [_entry]);
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });
      addTearDown(account.dispose);
      await account.refreshProfile();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: JournalPage(
              account: account,
              plantId: 7,
              onEntriesChanged: () => changes++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Buat catatan pertama'), findsNothing);
      expect(find.byTooltip('Keluar'), findsNothing);
      expect(queries, [
        {'plant': '7'},
      ]);

      await tester.tap(find.text('Tambah catatan'));
      await tester.pumpAndSettle();
      final name = find.widgetWithText(TextField, 'Nama tanaman');
      expect(tester.widget<TextField>(name).readOnly, isTrue);
      final activity = find.widgetWithText(
        DropdownButtonFormField<String>,
        'Aktivitas',
      );
      await tester.ensureVisible(activity);
      await tester.tap(activity);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Penyiraman').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Simpan catatan'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Simpan catatan'));
      await tester.pumpAndSettle();

      expect(saved, containsPair('plant', 7));
      expect(saved, isNot(contains('plant_name')));
      expect(saved, isNot(contains('plant_species')));
      expect(changes, 1);
      expect(collectionRequests, 1);
      expect(queries.last, {'plant': '7'});
      expect(find.text('Monstera koleksi'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'perawatan');
      await tester.tap(find.byTooltip('Cari'));
      await tester.pumpAndSettle();
      expect(collectionRequests, 1);
      expect(queries.last, {'plant': '7', 'q': 'perawatan'});
    },
  );
}

const _entry = {
  'id': 'journal-example',
  'plant': 7,
  'occurred_at': '2026-12-06T09:00:00Z',
  'plant_name': 'Monstera koleksi',
  'plant_species': 'Monstera deliciosa',
  'activity': 'watering',
  'activity_display': 'Penyiraman',
  'health_status': 'unknown',
  'health_status_display': 'Tidak diketahui',
};

http.Response _json(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

AccountController _account(http.Response Function(http.Request) handle) {
  final client = MockClient((request) async {
    return switch (request.url.path) {
      '/api/v1/akun/me/' => _json(
        mockProfileJson(userId: 3, username: 'gardener'),
      ),
      '/api/v1/akun/csrf/' => _json({'csrfToken': 'mock-token'}),
      _ => handle(request),
    };
  });
  return AccountController(
    AccountApi(
      DjangoSession(baseUrl: 'https://floranity.example', client: client),
    ),
  );
}
