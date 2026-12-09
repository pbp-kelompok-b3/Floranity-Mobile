import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';

/// Exception terstruktur untuk kegagalan permintaan API modul koleksi.
class KoleksiApiException implements Exception {
  const KoleksiApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const <String, List<String>>{},
    this.unauthorized = false,
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;
  final bool unauthorized;

  bool get isUnauthorized => unauthorized || statusCode == 401;
  bool get isForbidden => !isUnauthorized && statusCode == 403;
  bool get isNotFound => statusCode == 404;

  @override
  String toString() => message;
}

/// Client HTTP tipis di atas [DjangoSession] untuk endpoint `/api/v1/koleksi/`
/// dan `/api/v1/katalog/` pada backend Django REST Framework.
class KoleksiApiClient {
  const KoleksiApiClient(this.session);

  final DjangoSession session;

  static const Duration _requestTimeout = Duration(seconds: 15);
  static const Set<String> _unauthenticatedDetails = {
    'Authentication credentials were not provided.',
    'Data autentikasi tidak diberikan.',
  };

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final cleanPath = path.replaceFirst(RegExp(r'^/+'), '');
    final uri = session.endpoint(cleanPath, queryParameters: query);
    final request = http.Request(method, uri);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    try {
      return await session
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw const KoleksiApiException(
        'Koneksi ke server habis waktu. Periksa jaringan lalu coba lagi.',
      );
    } on http.ClientException {
      throw const KoleksiApiException(
        'Tidak dapat terhubung ke server Floranity. Periksa koneksi Anda.',
      );
    }
  }

  Object? _decodeBody(http.Response response) {
    if (response.bodyBytes.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  KoleksiApiException _buildError(http.Response response, Object? decoded) {
    final statusCode = response.statusCode;
    final fieldErrors = <String, List<String>>{};
    String? message;
    String? rawDetail;

    if (decoded is Map) {
      final detail = decoded['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        rawDetail = detail.trim();
        message = rawDetail;
      }
      final nonField = decoded['non_field_errors'];
      if (nonField is List && nonField.isNotEmpty) {
        fieldErrors['non_field_errors'] = nonField
            .map((e) => e.toString())
            .toList(growable: false);
        message ??= fieldErrors['non_field_errors']!.join(' ');
      }
      for (final entry in decoded.entries) {
        final key = entry.key.toString();
        if (key == 'detail' || key == 'non_field_errors') {
          continue;
        }
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          fieldErrors[key] = value
              .map((e) => e.toString())
              .toList(growable: false);
        } else if (value is String && value.trim().isNotEmpty) {
          fieldErrors[key] = <String>[value.trim()];
        }
      }
      if (message == null && fieldErrors.isNotEmpty) {
        message = fieldErrors.entries.first.value.join(' ');
      }
    }

    final isUnauth =
        statusCode == 401 ||
        (statusCode == 403 && _unauthenticatedDetails.contains(rawDetail));

    if (isUnauth) {
      message =
          'Sesi masuk tidak valid atau telah berakhir. Silakan masuk lagi.';
    } else if (statusCode == 403) {
      message ??= 'Anda tidak memiliki izin untuk mengakses tanaman ini.';
    } else if (statusCode == 404) {
      message ??= 'Data yang diminta tidak ditemukan.';
    } else if (statusCode >= 500) {
      message ??=
          'Terjadi gangguan pada server ($statusCode). Coba lagi nanti.';
    } else {
      message ??= 'Permintaan ke server gagal ($statusCode).';
    }

    return KoleksiApiException(
      message,
      statusCode: statusCode,
      fieldErrors: fieldErrors,
      unauthorized: isUnauth,
    );
  }

  T _expectJsonObject<T>(
    http.Response response,
    T Function(Map<String, dynamic> json) parser,
  ) {
    final decoded = _decodeBody(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) {
        return parser(decoded);
      }
      if (decoded is Map) {
        return parser(Map<String, dynamic>.from(decoded));
      }
      throw KoleksiApiException(
        'Format respons server tidak sesuai.',
        statusCode: response.statusCode,
      );
    }
    throw _buildError(response, decoded);
  }

  /// Mengambil daftar spesies katalog publik dengan filter dan paginasi.
  Future<KatalogListResponse> fetchKatalog({
    String query = '',
    String air = '',
    String cahaya = '',
    int page = 1,
  }) async {
    final safePage = page < 1 ? 1 : page;
    final params = <String, String>{'page': '$safePage'};
    final q = query.trim();
    if (q.isNotEmpty) params['q'] = q;
    if (air.trim().isNotEmpty) params['air'] = air.trim();
    if (cahaya.trim().isNotEmpty) params['cahaya'] = cahaya.trim();

    final response = await _send('GET', 'katalog/', query: params);
    return _expectJsonObject<KatalogListResponse>(
      response,
      KatalogListResponse.fromJson,
    );
  }

  /// Mengambil detail satu spesies dari katalog publik.
  Future<KatalogDetailResponse> fetchKatalogDetail(int spesiesId) async {
    final response = await _send('GET', 'katalog/$spesiesId/');
    return _expectJsonObject<KatalogDetailResponse>(
      response,
      KatalogDetailResponse.fromJson,
    );
  }

  /// Mengambil daftar tanaman koleksi pribadi milik pengguna yang login.
  Future<List<Tanaman>> fetchKoleksi({
    String query = '',
    String urut = 'terbaru',
  }) async {
    final params = <String, String>{};
    final q = query.trim();
    if (q.isNotEmpty) params['q'] = q;
    if (urut.trim().isNotEmpty) params['urut'] = urut.trim();

    final response = await _send('GET', 'koleksi/', query: params);
    final decoded = _decodeBody(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is List) {
        return decoded
            .map(
              (item) =>
                  Tanaman.fromJson(Map<String, dynamic>.from(item as Map)),
            )
            .toList(growable: false);
      }
      throw KoleksiApiException(
        'Format daftar koleksi dari server tidak sesuai.',
        statusCode: response.statusCode,
      );
    }
    throw _buildError(response, decoded);
  }

  /// Mengambil detail satu tanaman koleksi milik pengguna yang login.
  Future<Tanaman> fetchTanamanDetail(int tanamanId) async {
    final response = await _send('GET', 'koleksi/$tanamanId/');
    return _expectJsonObject<Tanaman>(response, Tanaman.fromJson);
  }

  /// Menambahkan tanaman baru ke koleksi pribadi (mendukung autofill `spesies_id`).
  Future<Tanaman> createTanaman(Tanaman draft) async {
    final response = await _send(
      'POST',
      'koleksi/',
      body: draft.toPayloadJson(),
    );
    return _expectJsonObject<Tanaman>(response, Tanaman.fromJson);
  }

  /// Memperbarui data tanaman yang sudah ada melalui PUT atau PATCH.
  Future<Tanaman> updateTanaman(
    int tanamanId,
    Tanaman draft, {
    bool partial = false,
  }) async {
    final response = await _send(
      partial ? 'PATCH' : 'PUT',
      'koleksi/$tanamanId/',
      body: draft.toPayloadJson(),
    );
    return _expectJsonObject<Tanaman>(response, Tanaman.fromJson);
  }

  /// Menghapus tanaman dari koleksi pribadi pengguna.
  Future<void> deleteTanaman(int tanamanId) async {
    final response = await _send('DELETE', 'koleksi/$tanamanId/');
    if (response.statusCode == 204 ||
        (response.statusCode >= 200 && response.statusCode < 300)) {
      return;
    }
    throw _buildError(response, _decodeBody(response));
  }
}
