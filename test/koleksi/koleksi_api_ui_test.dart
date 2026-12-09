import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';

void main() {
  const baseUrl = 'https://floranity.test';

  testWidgets(
    'Guest view shows login card without FAB, then loads collection after sign-in',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      tester.view.physicalSize = const Size(420, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final apiClient = KoleksiApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/v1/auth/token/' &&
              request.method == 'POST') {
            return http.Response(jsonEncode({'token': 'tok-123'}), 200);
          }
          if (request.url.path == '/api/v1/koleksi/' &&
              request.method == 'GET') {
            expect(request.headers['Authorization'], 'Token tok-123');
            return http.Response(
              jsonEncode([
                {
                  'id': 1,
                  'nama_panggilan': 'Monstera API',
                  'nama_ilmiah': 'Monstera deliciosa',
                  'lokasi': 'Ruang belajar',
                  'jumlah_jurnal': 2,
                },
              ]),
              200,
            );
          }
          if (request.url.path == '/api/v1/auth/logout/' &&
              request.method == 'POST') {
            return http.Response('', 204);
          }
          return http.Response('', 404);
        }),
        baseUrlOverride: baseUrl,
      );

      await tester.pumpWidget(
        MaterialApp(home: KoleksiPage(apiClient: apiClient)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Masuk untuk kelola koleksimu'), findsOneWidget);
      expect(find.text('Tambah tanaman'), findsNothing);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'rama');
      await tester.enterText(fields.at(1), 'secret123');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Masuk sebagai @rama'), findsOneWidget);
      expect(find.text('Monstera API'), findsOneWidget);
      expect(find.text('Tambah tanaman'), findsOneWidget);

      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();

      expect(find.text('Masuk untuk kelola koleksimu'), findsOneWidget);
      expect(find.text('Tambah tanaman'), findsNothing);
    },
  );

  testWidgets(
    'Authenticated KoleksiPage supports create, sort, debounced search, delete, and Journal handoff',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'floranity_koleksi_auth_token_v1': 'tok-auth',
        'floranity_koleksi_auth_username_v1': 'rama',
      });
      tester.view.physicalSize = const Size(420, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final serverPlants = <Map<String, dynamic>>[
        {
          'id': 1,
          'nama_panggilan': 'Zamioculcas Sudut',
          'nama_ilmiah': 'Zamioculcas zamiifolia',
          'lokasi': 'Teras',
          'tanggal_mulai': '2026-01-10',
          'jumlah_jurnal': 1,
        },
        {
          'id': 2,
          'nama_panggilan': 'Basil Dapur',
          'nama_ilmiah': 'Ocimum basilicum',
          'lokasi': 'Dapur',
          'tanggal_mulai': '2026-02-01',
          'jumlah_jurnal': 0,
        },
      ];
      final recordedGetQueries = <Map<String, String>>[];
      var deletedId = -1;

      final apiClient = KoleksiApiClient(
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/v1/koleksi/' &&
              request.method == 'GET') {
            recordedGetQueries.add(request.url.queryParameters);
            final q = (request.url.queryParameters['q'] ?? '').toLowerCase();
            final urut = request.url.queryParameters['urut'] ?? 'terbaru';
            var list = serverPlants
                .where(
                  (item) =>
                      q.isEmpty ||
                      (item['nama_panggilan'] as String).toLowerCase().contains(
                        q,
                      ),
                )
                .toList();
            if (urut == 'nama') {
              list.sort(
                (a, b) => (a['nama_panggilan'] as String).compareTo(
                  b['nama_panggilan'] as String,
                ),
              );
            }
            return http.Response(jsonEncode(list), 200);
          }
          if (request.url.path == '/api/v1/koleksi/' &&
              request.method == 'POST') {
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            final created = <String, dynamic>{
              'id': 3,
              'nama_panggilan': payload['nama_panggilan'],
              'nama_ilmiah': payload['nama_ilmiah'] ?? '',
              'lokasi': payload['lokasi'] ?? '',
              'tanggal_mulai': payload['tanggal_mulai'],
              'cahaya': payload['cahaya'] ?? '',
              'penyiraman': payload['penyiraman'] ?? '',
              'tingkat_kesulitan': payload['tingkat_kesulitan'] ?? '',
              'foto': payload['foto'] ?? '',
              'catatan': payload['catatan'] ?? '',
              'jumlah_jurnal': 0,
            };
            serverPlants.insert(0, created);
            return http.Response(jsonEncode(created), 201);
          }
          if (request.url.path.startsWith('/api/v1/koleksi/') &&
              request.method == 'DELETE') {
            final id = int.parse(
              request.url.pathSegments[request.url.pathSegments.length - 2],
            );
            deletedId = id;
            serverPlants.removeWhere((item) => item['id'] == id);
            return http.Response('', 204);
          }
          return http.Response('', 404);
        }),
        baseUrlOverride: baseUrl,
      );

      await tester.pumpWidget(
        MaterialApp(home: KoleksiPage(apiClient: apiClient)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Zamioculcas Sudut'), findsOneWidget);
      expect(find.text('Basil Dapur'), findsOneWidget);

      // 1. Tambah tanaman via form 3 langkah.
      await tester.tap(find.text('Tambah tanaman'));
      await tester.pumpAndSettle();
      expect(find.byType(TanamanFormScreen), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'Anggrek Balkon',
      );
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Anggrek Balkon'), findsOneWidget);

      // 2. Urutkan dengan chip Nama A-Z.
      await tester.tap(find.text('Nama A–Z'));
      await tester.pumpAndSettle();
      expect(recordedGetQueries.last['urut'], 'nama');

      // 3. Cari dengan debounce 300ms.
      await tester.enterText(find.byType(TextField), 'Anggrek');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(recordedGetQueries.last['q'], 'Anggrek');
      expect(find.text('Anggrek Balkon'), findsOneWidget);
      expect(find.text('Basil Dapur'), findsNothing);

      // 4. Buka detail tanaman -> cek link ke JournalPage.
      await tester.ensureVisible(find.text('Anggrek Balkon'));
      await tester.tap(find.text('Anggrek Balkon'));
      await tester.pumpAndSettle();
      expect(find.byType(TanamanDetailScreen), findsOneWidget);

      await tester.ensureVisible(find.text('Buka di modul Jurnal'));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka di modul Jurnal'));
      await tester.pumpAndSettle();
      expect(find.byType(JournalPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(TanamanDetailScreen), findsOneWidget);

      // 5. Hapus tanaman dari detail screen.
      await tester.ensureVisible(find.text('Hapus tanaman'));
      await tester.tap(find.text('Hapus tanaman'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, hapus'));
      await tester.pumpAndSettle();

      expect(deletedId, 3);
      expect(find.byType(TanamanDetailScreen), findsNothing);
      expect(find.text('Anggrek Balkon'), findsNothing);
    },
  );
}
