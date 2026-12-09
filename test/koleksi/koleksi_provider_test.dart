import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';

import 'koleksi_test_fixtures.dart';

void main() {
  group('KoleksiProvider', () {
    test('loadKoleksi saves cache on success and falls back to cache on 500 with NULLS LAST lama sort', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final cache = KoleksiCache();
      var returnError = false;

      final account = await createSignedInAccount(
        handler: (request) async {
          if (returnError) {
            return http.Response('Server Error', 500);
          }
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'nama_panggilan': 'Monstera meja',
                'nama_ilmiah': 'Monstera deliciosa',
                'tanggal_mulai': null,
                'jumlah_jurnal': 2,
              },
              {
                'id': 2,
                'nama_panggilan': 'Basil dapur',
                'nama_ilmiah': 'Ocimum basilicum',
                'tanggal_mulai': '2026-08-01',
                'jumlah_jurnal': 1,
              },
              {
                'id': 3,
                'nama_panggilan': 'Basil teras',
                'nama_ilmiah': 'Ocimum basilicum',
                'tanggal_mulai': '2026-03-01',
                'jumlah_jurnal': 0,
              },
            ]),
            200,
          );
        },
      );
      addTearDown(account.dispose);

      final provider = KoleksiProvider(
        apiClient: KoleksiApiClient(account.api.session),
        cache: cache,
        account: account,
      );

      await provider.loadKoleksi();
      expect(provider.koleksiStatus, KoleksiLoadStatus.success);
      expect(provider.koleksiFromCache, isFalse);
      expect(provider.koleksi, hasLength(3));
      expect(await cache.loadKoleksi(), hasLength(3));

      returnError = true;
      await provider.loadKoleksi(query: 'basil', urut: 'nama');
      expect(provider.koleksiStatus, KoleksiLoadStatus.success);
      expect(provider.koleksiFromCache, isTrue);
      expect(provider.koleksiError, isNotNull);
      expect(provider.koleksi.map((e) => e.namaPanggilan), [
        'Basil dapur',
        'Basil teras',
      ]);

      await provider.loadKoleksi(query: '', urut: 'lama');
      expect(provider.koleksi.map((e) => e.id), [3, 2, 1]);
    });

    test('loadKoleksi handles 401 by clearing session, resetting filters, and notifying account', () async {
      final account = await createSignedInAccount(
        handler: (_) async =>
            http.Response(jsonEncode({'detail': 'Invalid token'}), 401),
      );
      addTearDown(account.dispose);

      final provider = KoleksiProvider(
        apiClient: KoleksiApiClient(account.api.session),
        account: account,
      );

      await provider.loadKoleksi(query: 'basil', urut: 'nama');
      expect(account.profile, isNull);
      expect(account.sessionNotice, isNotNull);
      expect(provider.koleksiStatus, KoleksiLoadStatus.idle);
      expect(provider.koleksi, isEmpty);
      expect(provider.koleksiQuery, '');
      expect(provider.koleksiSort, 'terbaru');
    });

    test(
      'createTanaman updates optimistically and rolls back on failure',
      () async {
        final completer = Completer<http.Response>();
        var failCreate = false;

        final session = createMockSession((request) async {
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
        });
        addTearDown(session.close);

        final provider = KoleksiProvider(apiClient: KoleksiApiClient(session));

        final future = provider.createTanaman(
          const Tanaman(spesiesId: 1, namaPanggilan: 'Monstera baru'),
        );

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
      },
    );

    test(
      'updateTanaman and deleteTanaman support optimistic UI and rollback',
      () async {
        var failNext = false;

        final session = createMockSession((request) async {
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
        });
        addTearDown(session.close);

        final provider = KoleksiProvider(apiClient: KoleksiApiClient(session));
        await provider.loadKoleksi();
        expect(provider.koleksi.single.namaPanggilan, 'Basil lama');

        failNext = true;
        final failedUpdate = await provider.updateTanaman(
          10,
          const Tanaman(id: 10, namaPanggilan: 'Basil batal', lokasi: 'Teras'),
        );
        expect(failedUpdate, isNull);
        expect(provider.koleksi.single.namaPanggilan, 'Basil lama');

        failNext = false;
        final okUpdate = await provider.updateTanaman(
          10,
          const Tanaman(id: 10, namaPanggilan: 'Basil baru', lokasi: 'Balkon'),
        );
        expect(okUpdate, isNotNull);
        expect(provider.koleksi.single.namaPanggilan, 'Basil baru');

        failNext = true;
        final failedDelete = await provider.deleteTanaman(10);
        expect(failedDelete, isFalse);
        expect(provider.koleksi, hasLength(1));

        failNext = false;
        final okDelete = await provider.deleteTanaman(10);
        expect(okDelete, isTrue);
        expect(provider.koleksi, isEmpty);
      },
    );

    test('loadKatalog handles pagination, offline cache fallback with air/cahaya filters, and detail lookup', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final cache = KoleksiCache();
      var serverDown = false;

      final session = createMockSession((request) async {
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
              'results': page == 1
                  ? [
                      {
                        'id': 1,
                        'nama_umum': 'Monstera',
                        'nama_ilmiah': 'Monstera deliciosa',
                        'penyiraman': 'Rata-rata',
                        'cahaya': 'Teduh Sebagian',
                      },
                      {
                        'id': 3,
                        'nama_umum': 'Tomat',
                        'nama_ilmiah': 'Solanum lycopersicum',
                        'penyiraman': 'Sering',
                        'cahaya': 'Matahari Penuh',
                      },
                    ]
                  : [
                      {
                        'id': 4,
                        'nama_umum': 'Basil',
                        'nama_ilmiah': 'Ocimum basilicum',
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
      });
      addTearDown(session.close);

      final provider = KoleksiProvider(
        apiClient: KoleksiApiClient(session),
        cache: cache,
      );

      await provider.loadKatalog();
      expect(provider.katalogStatus, KoleksiLoadStatus.success);
      expect(provider.katalogPage, 1);
      expect(provider.katalogHasNext, isTrue);
      expect(provider.katalog.first.namaUmum, 'Monstera');

      await provider.loadKatalog(page: 2);
      expect(provider.katalogPage, 2);
      expect(provider.katalogHasNext, isFalse);
      expect(provider.katalog.single.namaUmum, 'Basil');

      final detail = await provider.fetchKatalogDetail(3002);
      expect(detail, isNotNull);
      expect(detail!.detailTerkunci, isTrue);

      serverDown = true;
      await provider.loadKatalog(
        query: '',
        air: 'frequent',
        cahaya: 'full_sun',
        page: 1,
      );
      expect(provider.katalogStatus, KoleksiLoadStatus.success);
      expect(provider.katalogFromCache, isTrue);
      expect(provider.katalog.single.namaUmum, 'Tomat');

      expect(await provider.fetchKatalogDetail(3002), isNull);
      expect(provider.katalogError, isNotNull);
    });

    test('clearKoleksiState resets filters, optimistic update preserves jumlahJurnal, and cache guards missing plugin', () async {
      final completer = Completer<http.Response>();
      final session = createMockSession((request) async {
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
      });
      addTearDown(session.close);

      final unsafeCache = KoleksiCache(
        preferencesProvider: () =>
            Future<SharedPreferences>.error(StateError('no storage plugin')),
      );
      await unsafeCache.saveKoleksi(const <Tanaman>[
        Tanaman(id: 1, namaPanggilan: 'Test'),
      ]);
      expect(await unsafeCache.loadKoleksi(), isEmpty);
      expect(await unsafeCache.loadKatalog(), isNull);

      final provider = KoleksiProvider(
        apiClient: KoleksiApiClient(session),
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
