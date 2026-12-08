import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';

void main() {
  const baseUrl = 'https://floranity.test';

  group('KoleksiApiClient', () {
    test('login returns token and handles validation errors', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), '$baseUrl/api/v1/auth/token/');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['username'] == 'rama' && body['password'] == 'rahasia') {
          return http.Response(jsonEncode({'token': 'abc123token'}), 200);
        }
        return http.Response(
          jsonEncode({
            'non_field_errors': ['Unable to log in with provided credentials.'],
          }),
          400,
        );
      });

      final client = KoleksiApiClient(
        httpClient: mockClient,
        baseUrlOverride: baseUrl,
      );

      final token = await client.login(username: ' rama ', password: 'rahasia');
      expect(token, 'abc123token');

      await expectLater(
        () => client.login(username: 'rama', password: 'salah'),
        throwsA(
          isA<KoleksiApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.fieldErrors['non_field_errors'],
                'non_field_errors',
                isNotEmpty,
              ),
        ),
      );
    });

    test('logout sends Authorization header and accepts 204', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), '$baseUrl/api/v1/auth/logout/');
        expect(request.headers['Authorization'], 'Token tok999');
        return http.Response('', 204);
      });

      final client = KoleksiApiClient(
        httpClient: mockClient,
        baseUrlOverride: baseUrl,
        tokenProvider: () => 'tok999',
      );

      await client.logout();
    });

    test(
      'fetchKatalog and fetchKatalogDetail query public catalog endpoints',
      () async {
        final mockClient = MockClient((request) async {
          expect(request.headers.containsKey('Authorization'), isFalse);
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

        final client = KoleksiApiClient(
          httpClient: mockClient,
          baseUrlOverride: baseUrl,
        );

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
      'koleksi CRUD methods send expected auth, params, and payloads',
      () async {
        final mockClient = MockClient((request) async {
          expect(request.headers['Authorization'], 'Token user-token');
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
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/koleksi/5/') {
            return http.Response(
              jsonEncode({'id': 5, 'nama_panggilan': 'Basil dapur'}),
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

        final client = KoleksiApiClient(
          httpClient: mockClient,
          baseUrlOverride: baseUrl,
          tokenProvider: () => 'user-token',
        );

        final items = await client.fetchKoleksi(query: 'basil', urut: 'nama');
        expect(items, hasLength(1));
        expect(items.first.jumlahJurnal, 2);

        final detail = await client.fetchTanamanDetail(5);
        expect(detail.namaPanggilan, 'Basil dapur');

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

    test(
      'maps 401, 403, 400 field errors, 500, and network exceptions',
      () async {
        var mode = '401';
        final mockClient = MockClient((request) async {
          switch (mode) {
            case '401':
              return http.Response(
                jsonEncode({'detail': 'Invalid token.'}),
                401,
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

        final client = KoleksiApiClient(
          httpClient: mockClient,
          baseUrlOverride: baseUrl,
        );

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

        mode = '403';
        await expectLater(
          () => client.fetchTanamanDetail(1),
          throwsA(
            isA<KoleksiApiException>().having(
              (e) => e.isForbidden,
              'isForbidden',
              true,
            ),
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
      },
    );
  });

  group('KoleksiCache', () {
    test('saves, loads, and clears koleksi & katalog cache safely', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final cache = KoleksiCache();

      await cache.saveKoleksi(const <Tanaman>[
        Tanaman(id: 1, namaPanggilan: 'Monstera meja', jumlahJurnal: 3),
      ]);
      final loadedKoleksi = await cache.loadKoleksi();
      expect(loadedKoleksi, hasLength(1));
      expect(loadedKoleksi.first.namaPanggilan, 'Monstera meja');
      expect(await cache.loadKoleksiUpdatedAt(), isNotNull);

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
      expect(await cache.loadKatalogUpdatedAt(), isNotNull);

      await cache.clearKoleksi();
      expect(await cache.loadKoleksi(), isEmpty);
      expect(await cache.loadKatalog(), isNotNull);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'floranity_koleksi_cache_v1': '{corrupt-json',
        'floranity_katalog_cache_v1': '[1,2,3]',
      });
      expect(await cache.loadKoleksi(), isEmpty);
      expect(await cache.loadKatalog(), isNull);
    });
  });
}
