import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/config/koleksi_config.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';

void main() {
  group('KoleksiConfig', () {
    test('resolveBaseUrl prioritizes API_BASE_URL over FLORANITY_BASE_URL', () {
      expect(
        KoleksiConfig.resolveBaseUrl(
          apiBaseUrl: 'https://api.floranity.test/api/v1/',
          floranityBaseUrl: 'https://fallback.floranity.test',
        ),
        'https://api.floranity.test',
      );
      expect(
        KoleksiConfig.resolveBaseUrl(
          apiBaseUrl: '',
          floranityBaseUrl: 'http://127.0.0.1:8000///',
        ),
        'http://127.0.0.1:8000',
      );
    });

    test('resolveBaseUrl uses platform defaults when env values are empty', () {
      expect(
        KoleksiConfig.resolveBaseUrl(
          apiBaseUrl: '',
          floranityBaseUrl: '',
          isWeb: true,
        ),
        'http://localhost:8000',
      );
      expect(
        KoleksiConfig.resolveBaseUrl(
          apiBaseUrl: '',
          floranityBaseUrl: '',
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'http://10.0.2.2:8000',
      );
      expect(
        KoleksiConfig.resolveBaseUrl(
          apiBaseUrl: '',
          floranityBaseUrl: '',
          isWeb: false,
          platform: TargetPlatform.windows,
        ),
        'http://127.0.0.1:8000',
      );
    });

    test('apiUri and resolveMediaUrl build valid API and media URLs', () {
      final listUri = KoleksiConfig.apiUri(
        '/koleksi/',
        baseUrlOverride: 'https://floranity.example.com/',
      );
      expect(
        listUri.toString(),
        'https://floranity.example.com/api/v1/koleksi/',
      );

      final searchUri = KoleksiConfig.apiUri(
        'katalog/',
        queryParameters: {'q': 'monstera', 'page': '2'},
        baseUrlOverride: 'https://floranity.example.com/api/v1',
      );
      expect(
        searchUri.toString(),
        'https://floranity.example.com/api/v1/katalog/?q=monstera&page=2',
      );

      expect(
        KoleksiConfig.resolveMediaUrl(
          '/media/tanaman/monstera.jpg',
          baseUrlOverride: 'http://10.0.2.2:8000/',
        ),
        'http://10.0.2.2:8000/media/tanaman/monstera.jpg',
      );
      expect(
        KoleksiConfig.resolveMediaUrl('https://cdn.example.com/a.jpg'),
        'https://cdn.example.com/a.jpg',
      );
      expect(KoleksiConfig.resolveMediaUrl('   '), '');
    });
  });

  group('Tanaman', () {
    test(
      'fromJson, toJson, toPayloadJson, copyWith, and preview conversion',
      () {
        final json = <String, dynamic>{
          'id': 12,
          'spesies_id': 1,
          'nama_panggilan': 'Monstera meja',
          'nama_ilmiah': 'Monstera deliciosa',
          'lokasi': 'Ruang kerja',
          'tanggal_mulai': '2026-04-10',
          'cahaya': 'Teduh Sebagian',
          'penyiraman': 'Rata-rata',
          'tingkat_kesulitan': 'Mudah',
          'foto': 'https://cdn.example.com/monstera.jpg',
          'catatan': 'Lap daun tiap minggu',
          'jumlah_jurnal': 4,
          'dibuat_pada': '2026-04-10T08:00:00Z',
          'diperbarui_pada': '2026-04-12T08:00:00Z',
        };

        final tanaman = Tanaman.fromJson(json);
        expect(tanaman.id, 12);
        expect(tanaman.spesiesId, 1);
        expect(tanaman.namaPanggilan, 'Monstera meja');
        expect(tanaman.jumlahJurnal, 4);
        expect(tanaman.toJson(), json);

        final payload = tanaman.toPayloadJson();
        expect(payload.containsKey('id'), isFalse);
        expect(payload.containsKey('jumlah_jurnal'), isFalse);
        expect(payload['spesies_id'], 1);
        expect(payload['nama_panggilan'], 'Monstera meja');

        final updated = tanaman.copyWith(
          namaPanggilan: 'Monstera sudut',
          tanggalMulai: null,
        );
        expect(updated.namaPanggilan, 'Monstera sudut');
        expect(updated.tanggalMulai, isNull);
        expect(updated.lokasi, 'Ruang kerja');

        final preview = updated.toPreviewItem();
        expect(preview, isA<TanamanItem>());
        expect(
          Tanaman.fromPreviewItem(preview).namaPanggilan,
          'Monstera sudut',
        );
      },
    );

    test(
      'fromJson applies defaults when optional or nullable fields are missing',
      () {
        final minimal = Tanaman.fromJson(const <String, dynamic>{
          'nama_panggilan': 'Kaktus mini',
        });

        expect(minimal.id, 0);
        expect(minimal.spesiesId, isNull);
        expect(minimal.namaIlmiah, '');
        expect(minimal.lokasi, '');
        expect(minimal.tanggalMulai, isNull);
        expect(minimal.jumlahJurnal, 0);
        expect(minimal.toPayloadJson().containsKey('spesies_id'), isFalse);
      },
    );
  });

  group('Spesies & Katalog responses', () {
    test('Spesies serialization and preview conversion work round-trip', () {
      final spesies = Spesies.fromJson(const <String, dynamic>{
        'id': 3,
        'nama_umum': 'Tomat',
        'nama_ilmiah': 'Solanum lycopersicum',
        'famili': 'Solanaceae',
        'cahaya': 'Matahari Penuh',
        'penyiraman': 'Sering',
        'tingkat_kesulitan': 'Sedang',
        'siklus': 'Semusim',
        'dalam_ruangan': 'Tidak',
        'deskripsi': 'Butuh sinar matahari penuh.',
        'gambar': 'https://cdn.example.com/tomat.jpg',
      });

      expect(spesies.id, 3);
      expect(spesies.namaUmum, 'Tomat');
      expect(spesies.toJson()['nama_ilmiah'], 'Solanum lycopersicum');

      final item = spesies.toPreviewItem();
      expect(item, isA<SpesiesItem>());
      expect(Spesies.fromPreviewItem(item).famili, 'Solanaceae');

      final emptyDefaults = Spesies.fromJson(const <String, dynamic>{});
      expect(emptyDefaults.id, 0);
      expect(emptyDefaults.namaUmum, '');
    });

    test(
      'KatalogListResponse and KatalogDetailResponse serialize nested data',
      () {
        final listResponse = KatalogListResponse.fromJson(
          const <String, dynamic>{
            'halaman': 2,
            'ada_halaman_berikut': true,
            'api_error': false,
            'results': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'nama_umum': 'Monstera',
                'nama_ilmiah': 'Monstera deliciosa',
              },
            ],
          },
        );

        expect(listResponse.halaman, 2);
        expect(listResponse.adaHalamanBerikut, isTrue);
        expect(listResponse.apiError, isFalse);
        expect(listResponse.results, hasLength(1));
        expect(listResponse.results.first.namaUmum, 'Monstera');
        expect(listResponse.toJson()['results'], hasLength(1));

        final detailResponse = KatalogDetailResponse.fromJson(
          const <String, dynamic>{
            'detail_terkunci': true,
            'spesies': <String, dynamic>{
              'id': 3005,
              'nama_umum': 'Tanaman Langka',
            },
          },
        );

        expect(detailResponse.detailTerkunci, isTrue);
        expect(detailResponse.spesies.id, 3005);
        expect(detailResponse.toJson()['detail_terkunci'], isTrue);
      },
    );
  });
}
