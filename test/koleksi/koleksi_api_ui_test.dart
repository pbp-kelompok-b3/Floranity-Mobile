import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';

import 'koleksi_test_fixtures.dart';

void main() {
  testWidgets(
    'Guest view shows login prompt without FAB, signs in via AuthScreen, then loads collection',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      tester.view.physicalSize = const Size(420, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final profile = mockProfileJson(userId: 7, username: 'rama');
      final session = createMockSession((request) async {
        if (request.url.path == '/api/v1/akun/login/' &&
            request.method == 'POST') {
          return http.Response(
            jsonEncode(profile),
            200,
            headers: {
              'content-type': 'application/json',
              'set-cookie': 'csrftoken=test-csrf; Path=/, sessionid=ses-123; HttpOnly; Path=/',
            },
          );
        }
        if (request.url.path == '/api/v1/akun/me/' && request.method == 'GET') {
          expect(request.headers['Cookie'], contains('sessionid=ses-123'));
          return http.Response(
            jsonEncode(profile),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/koleksi/' && request.method == 'GET') {
          expect(request.headers['Cookie'], contains('sessionid=ses-123'));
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
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/akun/logout/' &&
            request.method == 'POST') {
          return http.Response(
            '',
            204,
            headers: {'set-cookie': 'sessionid=""; Max-Age=0; Path=/'},
          );
        }
        return http.Response('', 404);
      });
      final account = AccountController(AccountApi(session));
      addTearDown(account.dispose);

      await tester.pumpWidget(MaterialApp(home: KoleksiPage(account: account)));
      await tester.pumpAndSettle();

      expect(find.text('Masuk untuk kelola koleksimu'), findsOneWidget);
      expect(find.text('Tambah tanaman'), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'rama');
      await tester.enterText(fields.at(1), 'secret123');
      final submitButton = find.widgetWithText(FilledButton, 'Masuk');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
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
      SharedPreferences.setMockInitialValues(<String, Object>{});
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

      final account = await createSignedInAccount(
        handler: (request) async {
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
            return http.Response(
              jsonEncode(list),
              200,
              headers: {'content-type': 'application/json'},
            );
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
            return http.Response(
              jsonEncode(created),
              201,
              headers: {'content-type': 'application/json'},
            );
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
          if (request.url.path == '/api/v1/journal/choices/') {
            return http.Response(
              jsonEncode({}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/v1/journal/') {
            return http.Response(
              jsonEncode([]),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('', 404);
        },
      );
      addTearDown(account.dispose);

      await tester.pumpWidget(MaterialApp(home: KoleksiPage(account: account)));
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

      // 4. Buka detail tanaman -> cek handoff ke JournalPage dengan sesi yang sama.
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
      expect(find.text('Catatan terbaru tampil lebih dulu.'), findsOneWidget);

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
