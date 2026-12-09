import 'dart:convert';

import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/screens/auth_screen.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/home/widgets/guest_banner.dart';
import 'package:floranity_mobile/home/widgets/home_quick_actions.dart';
import 'package:floranity_mobile/journal/widgets/journal_form.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../koleksi/koleksi_test_fixtures.dart' show mockProfileJson;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Guest can open registration and the public catalog from Beranda',
    (tester) async {
      final account = _account((request) => _json({'results': []}));
      addTearDown(account.dispose);
      await tester.pumpWidget(_app(account));
      await tester.pumpAndSettle();

      expect(find.text('Selamat datang di Floranity'), findsOneWidget);
      expect(find.text('Total Koleksi'), findsNothing);
      final register = find.descendant(
        of: find.byType(GuestBanner),
        matching: find.widgetWithText(OutlinedButton, 'Daftar'),
      );
      await tester.ensureVisible(register);
      await tester.tap(register);
      await tester.pumpAndSettle();
      final registerScreen = find.byWidgetPredicate(
        (widget) => widget is AuthScreen && widget.register,
      );
      expect(registerScreen, findsOneWidget);

      await Navigator.of(tester.element(registerScreen)).maybePop();
      await tester.pumpAndSettle();
      expect(registerScreen, findsNothing);
      final catalog = find.descendant(
        of: find.byType(HomeQuickActions),
        matching: find.text('Katalog Spesies'),
      );
      await tester.ensureVisible(catalog);
      await tester.tap(catalog);
      await tester.pumpAndSettle();
      expect(selectedNavigationLabel(tester), 'Koleksi');
      final tabs = tester.widget<TabBar>(
        find.descendant(
          of: find.byType(KoleksiPage),
          matching: find.byType(TabBar),
        ),
      );
      expect(tabs.controller?.index, 1);
    },
  );

  testWidgets(
    'Signed in dashboard loads data independently and opens the journal form',
    (tester) async {
      final account = _account((request) {
        return switch (request.url.path) {
          '/api/v1/akun/me/' => _json(
            mockProfileJson(userId: 3, username: 'gardener'),
          ),
          '/api/v1/schedule/' => _json({
            'groups': [
              {
                'entries': [
                  {
                    'id': 6,
                    'plant': 7,
                    'plant_name': 'Monstera',
                    'plant_species': 'Monstera deliciosa',
                    'scheduled_for': '2026-12-09',
                    'status': 'planned',
                    'recommendation': 'Periksa kelembapan tanah.',
                    'temperature_max_c': '30.0',
                  },
                ],
              },
            ],
          }),
          '/api/v1/koleksi/' => _json([
            {
              'id': 7,
              'nama_panggilan': 'Monstera',
              'nama_ilmiah': 'Monstera deliciosa',
            },
          ]),
          '/api/v1/journal/choices/' => _json({
            'activities': [
              {'value': 'watering', 'label': 'Penyiraman'},
            ],
          }),
          '/api/v1/journal/' => _json([]),
          _ => _json({'results': []}),
        };
      });
      addTearDown(account.dispose);
      await account.refreshProfile();
      await tester.pumpWidget(_app(account));
      await tester.pumpAndSettle();

      expect(find.text('Halo, @gardener'), findsOneWidget);
      expect(find.text('Maks. 30 °C'), findsOneWidget);
      expect(find.text('Periksa kelembapan tanah.'), findsOneWidget);
      expect(find.text('Total Koleksi'), findsOneWidget);
      final log = find.text('Catat Log');
      await tester.ensureVisible(log);
      await tester.tap(log);
      await tester.pumpAndSettle();
      expect(find.byType(JournalForm), findsOneWidget);
    },
  );
}

Widget _app(AccountController account) => ChangeNotifierProvider.value(
  value: account,
  child: const MaterialApp(home: MainNavigationPage()),
);

http.Response _json(Object data) => http.Response(
  jsonEncode(data),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

AccountController _account(http.Response Function(http.Request) handle) =>
    AccountController(
      AccountApi(
        DjangoSession(
          baseUrl: 'https://floranity.example',
          client: MockClient((request) async => handle(request)),
        ),
      ),
    );

String selectedNavigationLabel(WidgetTester tester) {
  final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
  return (bar.destinations[bar.selectedIndex] as NavigationDestination).label;
}
