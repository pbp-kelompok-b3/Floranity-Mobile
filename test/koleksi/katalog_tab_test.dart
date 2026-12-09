import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/widgets/katalog_tab.dart';

import 'koleksi_test_fixtures.dart';

KoleksiApiClient _sampleKatalogClient() {
  final session = createMockSession((request) async {
    if (request.url.path == '/api/v1/koleksi/') {
      return http.Response(
        jsonEncode(sampleTanamanList.map((e) => e.toJson()).toList()),
        200,
      );
    }
    if (request.url.path == '/api/v1/katalog/') {
      final q = (request.url.queryParameters['q'] ?? '').toLowerCase();
      final filtered = sampleSpesiesList.where((s) {
        if (q.isEmpty) return true;
        return s.namaUmum.toLowerCase().contains(q) ||
            s.namaIlmiah.toLowerCase().contains(q);
      }).toList();
      return http.Response(
        jsonEncode({
          'halaman': 1,
          'ada_halaman_berikut': false,
          'api_error': false,
          'results': filtered.map((e) => e.toJson()).toList(),
        }),
        200,
      );
    }
    return http.Response('', 404);
  });
  return KoleksiApiClient(session);
}

void main() {
  testWidgets('KatalogTab searches species and shows empty state on no match', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = _sampleKatalogClient();
    addTearDown(client.session.close);
    final provider = KoleksiProvider(apiClient: client);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KatalogTab(provider: provider, onSelectSpesies: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Tomat');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Solanum lycopersicum'), findsOneWidget);
    expect(find.text('Monstera deliciosa'), findsNothing);

    await tester.enterText(find.byType(TextField), 'TidakAda');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Hapus filter'), findsWidgets);
  });

  testWidgets('KoleksiPage switches between Koleksi Saya and Katalog Spesies', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final account = await createSignedInAccount(
      handler: (request) async {
        if (request.url.path == '/api/v1/koleksi/') {
          return http.Response(
            jsonEncode(sampleTanamanList.map((e) => e.toJson()).toList()),
            200,
          );
        }
        if (request.url.path == '/api/v1/katalog/') {
          return http.Response(
            jsonEncode({
              'halaman': 1,
              'ada_halaman_berikut': false,
              'api_error': false,
              'results': sampleSpesiesList.map((e) => e.toJson()).toList(),
            }),
            200,
          );
        }
        return http.Response('', 404);
      },
    );
    addTearDown(account.dispose);

    await tester.pumpWidget(MaterialApp(home: KoleksiPage(account: account)));
    await tester.pumpAndSettle();

    expect(find.text('Tambah tanaman'), findsOneWidget);

    await tester.tap(find.text('Katalog Spesies'));
    await tester.pumpAndSettle();

    expect(find.text('Cari spesies (misal: monstera, basil)'), findsOneWidget);
    expect(find.text('Tambah tanaman'), findsNothing);
  });
}
