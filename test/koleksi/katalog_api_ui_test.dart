import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/screens/katalog_detail_screen.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';
import 'package:floranity_mobile/koleksi/widgets/katalog_tab.dart';

void main() {
  const baseUrl = 'https://floranity.test';

  testWidgets(
    'KatalogTab debounces search and sends filter parameters to API',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      tester.view.physicalSize = const Size(420, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requests = <Map<String, String>>[];
      final apiClient = KoleksiApiClient(
        httpClient: MockClient((request) async {
          requests.add(request.url.queryParameters);
          final q = request.url.queryParameters['q'] ?? '';
          final results = q == 'tomat'
              ? [
                  {
                    'id': 3,
                    'nama_umum': 'Tomat',
                    'nama_ilmiah': 'Solanum lycopersicum',
                  },
                ]
              : [
                  {
                    'id': 1,
                    'nama_umum': 'Monstera',
                    'nama_ilmiah': 'Monstera deliciosa',
                  },
                ];
          return http.Response(
            jsonEncode({
              'halaman': 1,
              'ada_halaman_berikut': false,
              'api_error': false,
              'results': results,
            }),
            200,
          );
        }),
        baseUrlOverride: baseUrl,
      );

      final provider = KoleksiProvider(apiClient: apiClient);

      await tester.pumpWidget(
        ChangeNotifierProvider<KoleksiProvider>.value(
          value: provider,
          child: MaterialApp(
            home: Scaffold(body: KatalogTab(onSelectSpesies: (_) {})),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      expect(find.text('Monstera'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'tomat');
      await tester.pump(const Duration(milliseconds: 150));
      expect(requests, hasLength(1));

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(requests, hasLength(2));
      expect(requests.last['q'], 'tomat');
      expect(find.text('Solanum lycopersicum'), findsOneWidget);

      await tester.tap(find.text('Semua air'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sering').last);
      await tester.pumpAndSettle();

      expect(requests.last['air'], 'frequent');
    },
  );

  testWidgets('KatalogTab handles pagination controls', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(420, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final apiClient = KoleksiApiClient(
      httpClient: MockClient((request) async {
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        return http.Response(
          jsonEncode({
            'halaman': page,
            'ada_halaman_berikut': page == 1,
            'api_error': false,
            'results': [
              {
                'id': page,
                'nama_umum': page == 1
                    ? 'Monstera Halaman 1'
                    : 'Basil Halaman 2',
              },
            ],
          }),
          200,
        );
      }),
      baseUrlOverride: baseUrl,
    );

    final provider = KoleksiProvider(apiClient: apiClient);

    await tester.pumpWidget(
      ChangeNotifierProvider<KoleksiProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(body: KatalogTab(onSelectSpesies: (_) {})),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Monstera Halaman 1'), findsOneWidget);
    expect(find.text('Halaman 1'), findsOneWidget);

    await tester.ensureVisible(find.text('Berikutnya'));
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Basil Halaman 2'), findsOneWidget);
    expect(find.text('Halaman 2'), findsOneWidget);

    await tester.ensureVisible(find.text('Sebelumnya'));
    await tester.tap(find.text('Sebelumnya'));
    await tester.pumpAndSettle();

    expect(find.text('Monstera Halaman 1'), findsOneWidget);
  });

  testWidgets('KatalogTab shows error retry and offline cache banner', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(420, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var mode = 'error';
    final apiClient = KoleksiApiClient(
      httpClient: MockClient((request) async {
        if (mode == 'ok') {
          return http.Response(
            jsonEncode({
              'halaman': 1,
              'ada_halaman_berikut': false,
              'api_error': false,
              'results': [
                {'id': 1, 'nama_umum': 'Monstera Cache'},
              ],
            }),
            200,
          );
        }
        return http.Response('Server Error', 500);
      }),
      baseUrlOverride: baseUrl,
    );

    final provider = KoleksiProvider(
      apiClient: apiClient,
      cache: KoleksiCache(),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<KoleksiProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(body: KatalogTab(onSelectSpesies: (_) {})),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Coba lagi'), findsOneWidget);

    mode = 'ok';
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Monstera Cache'), findsOneWidget);

    mode = 'error';
    await provider.loadKatalog();
    await tester.pumpAndSettle();
    expect(
      find.text('Menampilkan data katalog tersimpan (offline).'),
      findsOneWidget,
    );
    expect(find.text('Monstera Cache'), findsOneWidget);
  });

  testWidgets(
    'KatalogDetailScreen loads full details via detailLoader and passes updated species',
    (tester) async {
      SpesiesItem? added;

      await tester.pumpWidget(
        MaterialApp(
          home: KatalogDetailScreen(
            spesies: const SpesiesItem(id: 3005, namaUmum: 'Calathea Ringkas'),
            detailLoader: (_) async => const KatalogDetailResponse(
              detailTerkunci: true,
              spesies: Spesies(
                id: 3005,
                namaUmum: 'Calathea Lengkap',
                namaIlmiah: 'Calathea orbifolia',
                cahaya: 'Teduh Sebagian',
                deskripsi: 'Memiliki daun bergaris perak.',
              ),
            ),
            onAddSpesies: (spesies) => added = spesies,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Calathea Lengkap'), findsWidgets);
      expect(find.textContaining('paket berbayar'), findsOneWidget);
      expect(find.text('Memiliki daun bergaris perak.'), findsOneWidget);

      await tester.ensureVisible(find.text('Tambah ke koleksi saya'));
      await tester.tap(find.text('Tambah ke koleksi saya'));
      expect(added?.namaUmum, 'Calathea Lengkap');
    },
  );
}
