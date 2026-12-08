import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_auth_state.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';

void main() {
  const baseUrl = 'https://floranity.test';

  group('KoleksiProvider', () {
    test(
      'loadKoleksi saves cache on success and falls back to cache on 500',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final cache = KoleksiCache();
        var returnError = false;

        final apiClient = KoleksiApiClient(
          httpClient: MockClient((request) async {
            if (returnError) {
              return http.Response('Server Error', 500);
            }
            return http.Response(
              jsonEncode([
                {
                  'id': 1,
                  'nama_panggilan': 'Monstera meja',
                  'nama_ilmiah': 'Monstera deliciosa',
                  'jumlah_jurnal': 2,
                },
                {
                  'id': 2,
                  'nama_panggilan': 'Basil dapur',
                  'nama_ilmiah': 'Ocimum basilicum',
                  'jumlah_jurnal': 1,
                },
              ]),
              200,
            );
          }),
          baseUrlOverride: baseUrl,
        );

        final auth = KoleksiAuthState(
          apiClient: apiClient,
          cache: cache,
          initialToken: 'tok-1',
          initialUsername: 'rama',
        );
        final provider = KoleksiProvider(
          apiClient: apiClient,
          cache: cache,
          authState: auth,
        );

        await provider.loadKoleksi();
        expect(provider.koleksiStatus, KoleksiLoadStatus.success);
        expect(provider.koleksiFromCache, isFalse);
        expect(provider.koleksi, hasLength(2));
        expect(await cache.loadKoleksi(), hasLength(2));

        returnError = true;
        await provider.loadKoleksi(query: 'basil', urut: 'nama');
        expect(provider.koleksiStatus, KoleksiLoadStatus.success);
        expect(provider.koleksiFromCache, isTrue);
        expect(provider.koleksiError, isNotNull);
        expect(provider.koleksi.single.namaPanggilan, 'Basil dapur');
      },
    );

    test(
      'loadKoleksi handles 401 by triggering authState.handleUnauthorized',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          KoleksiAuthState.tokenStorageKey: 'bad-tok',
        });
        final apiClient = KoleksiApiClient(
          httpClient: MockClient(
            (_) async =>
                http.Response(jsonEncode({'detail': 'Invalid token'}), 401),
          ),
          baseUrlOverride: baseUrl,
        );
        final auth = KoleksiAuthState(
          apiClient: apiClient,
          initialToken: 'bad-tok',
          initialUsername: 'rama',
        );
        final provider = KoleksiProvider(apiClient: apiClient, authState: auth);

        await provider.loadKoleksi();
        expect(auth.isAuthenticated, isFalse);
        expect(provider.koleksiStatus, KoleksiLoadStatus.idle);
        expect(provider.koleksi, isEmpty);
      },
    );

    test('createTanaman updates optimistically and rolls back on failure', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final completer = Completer<http.Response>();
      var failCreate = false;

      final apiClient = KoleksiApiClient(
        httpClient: MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/koleksi/') {
            if (failCreate) {
              return http.Response(
                jsonEncode({
                  'nama_panggilan': ['Nama tidak valid.'],
                }),
                400,
              );
            }
            return completer.future;
          }
          return http.Response(jsonEncode([]), 200);
        }),
        baseUrlOverride: baseUrl,
      );

      final provider = KoleksiProvider(apiClient: apiClient);

      final future = provider.createTanaman(
        const Tanaman(spesiesId: 1, namaPanggilan: 'Monstera baru'),
      );

      // Sebelum server membalas, item sudah muncul dengan ID sementara negatif.
      expect(provider.koleksi, hasLength(1));
      expect(provider.koleksi.first.id, lessThan(0));
      expect(provider.koleksi.first.namaPanggilan, 'Monstera baru');

      completer.complete(
        http.Response(
          jsonEncode({
            'id': 42,
            'spesies_id': 1,
            'nama_panggilan': 'Monstera baru',
            'cahaya': 'Teduh Sebagian',
          }),
          201,
        ),
      );

      final created = await future;
      expect(created, isNotNull);
      expect(created!.id, 42);
      expect(provider.koleksi.single.id, 42);
      expect(provider.koleksi.single.cahaya, 'Teduh Sebagian');

      failCreate = true;
      final failed = await provider.createTanaman(
        const Tanaman(namaPanggilan: 'Gagal'),
      );
      expect(failed, isNull);
      expect(provider.koleksiError, 'Nama tidak valid.');
      expect(provider.koleksi, hasLength(1));
      expect(provider.koleksi.single.id, 42);
    });

    test(
      'updateTanaman and deleteTanaman support optimistic UI and rollback',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        var failNext = false;

        final apiClient = KoleksiApiClient(
          httpClient: MockClient((request) async {
            if (request.method == 'GET') {
              return http.Response(
                jsonEncode([
                  {'id': 10, 'nama_panggilan': 'Basil lama', 'lokasi': 'Dapur'},
                ]),
                200,
              );
            }
            if (failNext) {
              return http.Response('Server Error', 500);
            }
            if (request.method == 'PUT') {
              return http.Response(
                jsonEncode({
                  'id': 10,
                  'nama_panggilan': 'Basil baru',
                  'lokasi': 'Balkon',
                }),
                200,
              );
            }
            if (request.method == 'DELETE') {
              return http.Response('', 204);
            }
            return http.Response('', 404);
          }),
          baseUrlOverride: baseUrl,
        );

        final provider = KoleksiProvider(apiClient: apiClient);
        await provider.loadKoleksi();
        expect(provider.koleksi.single.namaPanggilan, 'Basil lama');

        // Update gagal -> rollback ke 'Basil lama'.
        failNext = true;
        final failedUpdate = await provider.updateTanaman(
          10,
          const Tanaman(id: 10, namaPanggilan: 'Basil batal', lokasi: 'Teras'),
        );
        expect(failedUpdate, isNull);
        expect(provider.koleksi.single.namaPanggilan, 'Basil lama');

        // Update sukses -> 'Basil baru'.
        failNext = false;
        final okUpdate = await provider.updateTanaman(
          10,
          const Tanaman(id: 10, namaPanggilan: 'Basil baru', lokasi: 'Balkon'),
        );
        expect(okUpdate, isNotNull);
        expect(provider.koleksi.single.namaPanggilan, 'Basil baru');

        // Delete gagal -> item kembali ke daftar.
        failNext = true;
        final failedDelete = await provider.deleteTanaman(10);
        expect(failedDelete, isFalse);
        expect(provider.koleksi, hasLength(1));

        // Delete sukses -> daftar kosong.
        failNext = false;
        final okDelete = await provider.deleteTanaman(10);
        expect(okDelete, isTrue);
        expect(provider.koleksi, isEmpty);
      },
    );

    test('loadKatalog handles pagination, offline cache fallback, and detail lookup', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final cache = KoleksiCache();
      var serverDown = false;

      final apiClient = KoleksiApiClient(
        httpClient: MockClient((request) async {
          if (serverDown) {
            throw http.ClientException('Offline');
          }
          if (request.url.path == '/api/v1/katalog/') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            return http.Response(
              jsonEncode({
                'halaman': page,
                'ada_halaman_berikut': page == 1,
                'api_error': false,
                'results': [
                  {
                    'id': page,
                    'nama_umum': page == 1 ? 'Monstera' : 'Tomat',
                    'nama_ilmiah': page == 1
                        ? 'Monstera deliciosa'
                        : 'Solanum lycopersicum',
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path == '/api/v1/katalog/3002/') {
            return http.Response(
              jsonEncode({
                'detail_terkunci': true,
                'spesies': {'id': 3002, 'nama_umum': 'Calathea Premium'},
              }),
              200,
            );
          }
          return http.Response('', 404);
        }),
        baseUrlOverride: baseUrl,
      );

      final provider = KoleksiProvider(apiClient: apiClient, cache: cache);

      await provider.loadKatalog();
      expect(provider.katalogStatus, KoleksiLoadStatus.success);
      expect(provider.katalogPage, 1);
      expect(provider.katalogHasNext, isTrue);
      expect(provider.katalog.single.namaUmum, 'Monstera');

      await provider.loadKatalog(page: 2);
      expect(provider.katalogPage, 2);
      expect(provider.katalogHasNext, isFalse);
      expect(provider.katalog.single.namaUmum, 'Tomat');

      final detail = await provider.fetchKatalogDetail(3002);
      expect(detail, isNotNull);
      expect(detail!.detailTerkunci, isTrue);

      serverDown = true;
      await provider.loadKatalog(query: 'monstera', page: 1);
      expect(provider.katalogStatus, KoleksiLoadStatus.success);
      expect(provider.katalogFromCache, isTrue);
      expect(provider.katalog.single.namaUmum, 'Monstera');

      expect(await provider.fetchKatalogDetail(3002), isNull);
      expect(provider.katalogError, isNotNull);
    });

    test('clearKoleksiState resets filters, optimistic update preserves jumlahJurnal, and cache guards missing plugin', () async {
      final completer = Completer<http.Response>();
      final apiClient = KoleksiApiClient(
        httpClient: MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode([
                {'id': 7, 'nama_panggilan': 'Monstera', 'jumlah_jurnal': 5},
              ]),
              200,
            );
          }
          if (request.method == 'PUT') {
            return completer.future;
          }
          return http.Response('', 404);
        }),
        baseUrlOverride: baseUrl,
      );

      final unsafeCache = KoleksiCache(
        preferencesProvider: () =>
            Future<SharedPreferences>.error(StateError('no storage plugin')),
      );
      await unsafeCache.saveKoleksi(const <Tanaman>[
        Tanaman(id: 1, namaPanggilan: 'Test'),
      ]);
      expect(await unsafeCache.loadKoleksi(), isEmpty);
      expect(await unsafeCache.loadKatalog(), isNull);
      await unsafeCache.clearAll();

      final provider = KoleksiProvider(
        apiClient: apiClient,
        cache: unsafeCache,
      );
      await provider.loadKoleksi(query: 'Monstera', urut: 'nama');
      expect(provider.koleksiQuery, 'Monstera');
      expect(provider.koleksiSort, 'nama');

      final updateFuture = provider.updateTanaman(
        7,
        const Tanaman(id: 7, namaPanggilan: 'Monstera Baru'),
      );
      expect(provider.koleksi.single.namaPanggilan, 'Monstera Baru');
      expect(provider.koleksi.single.jumlahJurnal, 5);

      completer.complete(
        http.Response(
          jsonEncode({
            'id': 7,
            'nama_panggilan': 'Monstera Baru',
            'jumlah_jurnal': 5,
          }),
          200,
        ),
      );
      await updateFuture;

      provider.clearKoleksiState();
      expect(provider.koleksi, isEmpty);
      expect(provider.koleksiQuery, '');
      expect(provider.koleksiSort, 'terbaru');
    });
  });
}
