import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';

import 'koleksi_test_fixtures.dart';

void main() {
  group('KoleksiApiClient', () {
    test(
      'fetchKatalog and fetchKatalogDetail query public catalog endpoints',
      () async {
        final session = createMockSession((request) async {
          if (request.url.path == '/api/v1/katalog/') {
            expect(request.url.queryParameters, <String, String>{
              'page': '2',
              'q': 'monstera',
              'air': 'average',
              'cahaya': 'part_shade',
            });
            return http.Response(
              jsonEncode({
                'halaman': 2,
                'ada_halaman_berikut': true,
                'api_error': false,
                'results': [
                  {'id': 1, 'nama_umum': 'Monstera'},
                ],
              }),
              200,
            );
          }
          if (request.url.path == '/api/v1/katalog/3001/') {
            return http.Response(
              jsonEncode({
                'detail_terkunci': true,
                'spesies': {'id': 3001, 'nama_umum': 'Anggrek Langka'},
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'detail': 'Spesies tidak ditemukan.'}),
            404,
          );
        });
        addTearDown(session.close);

        final client = KoleksiApiClient(session);

        final list = await client.fetchKatalog(
          query: ' monstera ',
          air: 'average',
          cahaya: 'part_shade',
          page: 2,
        );
        expect(list.halaman, 2);
        expect(list.adaHalamanBerikut, isTrue);
        expect(list.results.single.namaUmum, 'Monstera');

        final detail = await client.fetchKatalogDetail(3001);
        expect(detail.detailTerkunci, isTrue);
        expect(detail.spesies.namaUmum, 'Anggrek Langka');

        await expectLater(
          () => client.fetchKatalogDetail(9999),
          throwsA(
            isA<KoleksiApiException>().having(
              (e) => e.isNotFound,
              'isNotFound',
              true,
            ),
          ),
        );
      },
    );

    test(
      'koleksi CRUD methods send expected params, CSRF headers, and payloads',
      () async {
        final session = createMockSession((request) async {
          if (request.method != 'GET') {
            expect(request.headers['X-CSRFToken'], 'test-csrf');
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/koleksi/') {
            expect(request.url.queryParameters, <String, String>{
              'q': 'basil',
              'urut': 'nama',
            });
            return http.Response(
              jsonEncode([
                {'id': 5, 'nama_panggilan': 'Basil dapur', 'jumlah_jurnal': 2},
              ]),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/koleksi/') {
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            expect(payload['spesies_id'], 4);
            expect(payload['nama_panggilan'], 'Basil baru');
            expect(payload.containsKey('id'), isFalse);
            return http.Response(
              jsonEncode({
                'id': 11,
                'spesies_id': 4,
                'nama_panggilan': 'Basil baru',
                'cahaya': 'Matahari Penuh',
              }),
              201,
            );
          }
          if ((request.method == 'PUT' || request.method == 'PATCH') &&
              request.url.path == '/api/v1/koleksi/11/') {
            return http.Response(
              jsonEncode({'id': 11, 'nama_panggilan': 'Basil balkon'}),
              200,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path == '/api/v1/koleksi/11/') {
            return http.Response('', 204);
          }
          return http.Response('', 404);
        });
        addTearDown(session.close);

        final client = KoleksiApiClient(session);

        final items = await client.fetchKoleksi(query: 'basil', urut: 'nama');
        expect(items, hasLength(1));
        expect(items.first.jumlahJurnal, 2);

        final created = await client.createTanaman(
          const Tanaman(spesiesId: 4, namaPanggilan: 'Basil baru'),
        );
        expect(created.id, 11);
        expect(created.cahaya, 'Matahari Penuh');

        final putUpdated = await client.updateTanaman(
          11,
          const Tanaman(id: 11, namaPanggilan: 'Basil balkon'),
        );
        expect(putUpdated.namaPanggilan, 'Basil balkon');

        final patchUpdated = await client.updateTanaman(
          11,
          const Tanaman(id: 11, namaPanggilan: 'Basil balkon'),
          partial: true,
        );
        expect(patchUpdated.namaPanggilan, 'Basil balkon');

        await client.deleteTanaman(11);
      },
    );

    test('maps 401, 403 unauthenticated/forbidden, 400 field errors, 500, and network exceptions', () async {
      var mode = '401';
      final session = createMockSession((request) async {
        switch (mode) {
          case '401':
            return http.Response(jsonEncode({'detail': 'Invalid token.'}), 401);
          case '403-unauth':
            return http.Response(
              jsonEncode({
                'detail': 'Authentication credentials were not provided.',
              }),
              403,
            );
          case '403':
            return http.Response(jsonEncode({'detail': 'Forbidden'}), 403);
          case '400':
            return http.Response(
              jsonEncode({
                'nama_panggilan': ['Nama panggilan tidak boleh kosong.'],
              }),
              400,
            );
          case '500':
            return http.Response('Server Error', 500);
          default:
            throw http.ClientException('Socket closed');
        }
      });
      addTearDown(session.close);

      final client = KoleksiApiClient(session);

      await expectLater(
        () => client.fetchKoleksi(),
        throwsA(
          isA<KoleksiApiException>().having(
            (e) => e.isUnauthorized,
            'isUnauthorized',
            true,
          ),
        ),
      );

      mode = '403-unauth';
      await expectLater(
        () => client.fetchKoleksi(),
        throwsA(
          isA<KoleksiApiException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', true)
              .having((e) => e.isForbidden, 'isForbidden', false),
        ),
      );

      mode = '403';
      await expectLater(
        () => client.deleteTanaman(1),
        throwsA(
          isA<KoleksiApiException>()
              .having((e) => e.isForbidden, 'isForbidden', true)
              .having((e) => e.isUnauthorized, 'isUnauthorized', false),
        ),
      );

      mode = '400';
      await expectLater(
        () => client.createTanaman(const Tanaman(namaPanggilan: '')),
        throwsA(
          isA<KoleksiApiException>().having(
            (e) => e.fieldErrors['nama_panggilan'],
            'nama_panggilan error',
            ['Nama panggilan tidak boleh kosong.'],
          ),
        ),
      );

      mode = '500';
      await expectLater(
        () => client.fetchKatalog(),
        throwsA(
          isA<KoleksiApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            500,
          ),
        ),
      );

      mode = 'network';
      await expectLater(
        () => client.fetchKatalog(),
        throwsA(
          isA<KoleksiApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            isNull,
          ),
        ),
      );
    });
  });

  group('KoleksiCache', () {
    test('saves, loads, scopes by account, and clears koleksi & katalog cache safely', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      String? activeScope = 'https://floranity.test:1';
      final cache = KoleksiCache(accountScope: () => activeScope);

      await cache.saveKoleksi(const <Tanaman>[
        Tanaman(id: 1, namaPanggilan: 'Monstera meja', jumlahJurnal: 3),
      ]);
      final loadedKoleksi = await cache.loadKoleksi();
      expect(loadedKoleksi, hasLength(1));
      expect(loadedKoleksi.first.namaPanggilan, 'Monstera meja');

      activeScope = 'https://floranity.test:2';
      expect(await cache.loadKoleksi(), isEmpty);

      activeScope = 'https://floranity.test:1';
      await cache.saveKatalog(
        const KatalogListResponse(
          halaman: 1,
          adaHalamanBerikut: false,
          results: <Spesies>[Spesies(id: 1, namaUmum: 'Monstera')],
        ),
      );
      final loadedKatalog = await cache.loadKatalog();
      expect(loadedKatalog, isNotNull);
      expect(loadedKatalog!.results.single.namaUmum, 'Monstera');

      await cache.clearKoleksi();
      expect(await cache.loadKoleksi(), isEmpty);
      expect(await cache.loadKatalog(), isNotNull);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'floranity_koleksi_cache_v1:https://floranity.test:1': '{corrupt-json',
        'floranity_katalog_cache_v1': '[1,2,3]',
      });
      expect(await cache.loadKoleksi(), isEmpty);
      expect(await cache.loadKatalog(), isNull);
    });
  });
}
