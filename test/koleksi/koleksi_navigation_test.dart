import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/screens/katalog_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';

KoleksiApiClient _sampleNavigationApiClient() {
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
      if (request.url.path == '/api/v1/katalog/1/') {
        return http.Response(
          jsonEncode({
            'detail_terkunci': false,
            'spesies': sampleSpesiesList.first.toJson(),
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
  testWidgets('KoleksiPage navigates to TanamanDetailScreen on card tap', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'floranity_koleksi_auth_token_v1': 'tok-nav',
      'floranity_koleksi_auth_username_v1': 'rama',
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: KoleksiPage(apiClient: _sampleNavigationApiClient())),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Monstera meja belajar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monstera meja belajar'));
    await tester.pumpAndSettle();

    expect(find.byType(TanamanDetailScreen), findsOneWidget);
    expect(find.text('Buka di modul Jurnal'), findsOneWidget);
  });

  testWidgets(
    'KoleksiPage navigates from Katalog to KatalogDetailScreen and pre-filled form',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'floranity_koleksi_auth_token_v1': 'tok-nav',
        'floranity_koleksi_auth_username_v1': 'rama',
      });
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(home: KoleksiPage(apiClient: _sampleNavigationApiClient())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Katalog Spesies'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Monstera'));
      await tester.pumpAndSettle();

      expect(find.byType(KatalogDetailScreen), findsOneWidget);

      await tester.ensureVisible(find.text('Tambah ke koleksi saya'));
      await tester.tap(find.text('Tambah ke koleksi saya'));
      await tester.pumpAndSettle();

      expect(find.byType(TanamanFormScreen), findsOneWidget);
      expect(find.text('Monstera'), findsOneWidget);
    },
  );
}
