import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/widgets/katalog_tab.dart';

KoleksiApiClient _sampleApiClient() {
  return KoleksiApiClient(
    httpClient: MockClient((request) async {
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
    }),
    baseUrlOverride: 'https://floranity.test',
  );
}

void main() {
  testWidgets('KatalogTab searches species and shows empty state on no match', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: KatalogTab(onSelectSpesies: (_) {})),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Tomat');
    await tester.pumpAndSettle();
    expect(find.text('Solanum lycopersicum'), findsOneWidget);
    expect(find.text('Monstera deliciosa'), findsNothing);

    await tester.enterText(find.byType(TextField), 'TidakAda');
    await tester.pumpAndSettle();
    expect(find.text('Hapus filter'), findsWidgets);
  });

  testWidgets('KoleksiPage switches between Koleksi Saya and Katalog Spesies', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'floranity_koleksi_auth_token_v1': 'tok-tab',
      'floranity_koleksi_auth_username_v1': 'rama',
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: KoleksiPage(apiClient: _sampleApiClient())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tambah tanaman'), findsOneWidget);

    await tester.tap(find.text('Katalog Spesies'));
    await tester.pumpAndSettle();

    expect(find.text('Cari spesies (misal: monstera, basil)'), findsOneWidget);
    expect(find.text('Tambah tanaman'), findsNothing);
  });
}
