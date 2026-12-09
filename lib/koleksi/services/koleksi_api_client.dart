import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/koleksi/config/koleksi_config.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';

/// Exception terstruktur untuk kegagalan permintaan API modul koleksi.
class KoleksiApiException implements Exception {
  const KoleksiApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const <String, List<String>>{},
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;

  @override
  String toString() => message;
}

/// Client HTTP untuk seluruh endpoint `/api/v1/koleksi/`, `/api/v1/katalog/`,
/// dan `/api/v1/auth/` pada backend Django REST Framework.
class KoleksiApiClient {
  KoleksiApiClient({
    http.Client? httpClient,
    this.session,
    this.baseUrlOverride,
    this.tokenProvider,
    this.timeout = KoleksiConfig.requestTimeout,
  }) : _httpClient = session ?? httpClient ?? http.Client(),
       _ownsClient = session == null && httpClient == null;

  final DjangoSession? session;
  final http.Client _httpClient;
  final bool _ownsClient;
  final String? baseUrlOverride;
  final String? Function()? tokenProvider;
  final Duration timeout;

  /// Menutup client HTTP internal jika dibuat oleh [KoleksiApiClient].
  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  Map<String, String> _headers({
    bool includeAuth = false,
    bool hasJsonBody = false,
    String? tokenOverride,
  }) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (hasJsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    if (includeAuth && session == null) {
      final token = (tokenOverride ?? tokenProvider?.call() ?? '').trim();
      if (token.isNotEmpty) {
        headers['Authorization'] = 'Token $token';
      }
    }
    return headers;
  }

  Uri _uri(String path, {Map<String, String>? queryParameters}) {
    if (session case final shared?) {
      return shared.endpoint(path, queryParameters: queryParameters);
    }
    return KoleksiConfig.apiUri(
      path,
      queryParameters: queryParameters,
      baseUrlOverride: baseUrlOverride,
    );
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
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

    if (decoded is Map) {
      final detail = decoded['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        message = detail.trim();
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
        final firstEntry = fieldErrors.entries.first;
        message = firstEntry.value.join(' ');
      }
    }

    if (statusCode == 401) {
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

  /// Login dengan username dan password untuk memperoleh DRF token.
  Future<String> login({
    required String username,
    required String password,
  }) async {
    final response = await _send(
      () => _httpClient.post(
        _uri('auth/token/'),
        headers: _headers(hasJsonBody: true),
        body: jsonEncode(<String, String>{
          'username': username.trim(),
          'password': password,
        }),
      ),
    );
    return _expectJsonObject<String>(response, (json) {
      final token = json['token'];
      if (token is! String || token.trim().isEmpty) {
        throw KoleksiApiException(
          'Token autentikasi tidak ditemukan pada respons server.',
          statusCode: response.statusCode,
        );
      }
      return token.trim();
    });
  }

  /// Mencabut token autentikasi saat pengguna keluar.
  Future<void> logout({String? token}) async {
    final response = await _send(
      () => _httpClient.post(
        _uri('auth/logout/'),
        headers: _headers(includeAuth: true, tokenOverride: token),
      ),
    );
    if (response.statusCode == 204 ||
        (response.statusCode >= 200 && response.statusCode < 300)) {
      return;
    }
    throw _buildError(response, _decodeBody(response));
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

    final response = await _send(
      () => _httpClient.get(
        _uri('katalog/', queryParameters: params),
        headers: _headers(),
      ),
    );
    return _expectJsonObject<KatalogListResponse>(
      response,
      KatalogListResponse.fromJson,
    );
  }

  /// Mengambil detail satu spesies dari katalog publik.
  Future<KatalogDetailResponse> fetchKatalogDetail(int spesiesId) async {
    final response = await _send(
      () => _httpClient.get(_uri('katalog/$spesiesId/'), headers: _headers()),
    );
    return _expectJsonObject<KatalogDetailResponse>(
      response,
      KatalogDetailResponse.fromJson,
    );
  }

  /// Mengambil daftar tanaman koleksi pribadi milik pengguna yang login.
  Future<List<Tanaman>> fetchKoleksi({
    String query = '',
    String urut = 'terbaru',
    String? token,
  }) async {
    final params = <String, String>{};
    final q = query.trim();
    if (q.isNotEmpty) params['q'] = q;
    if (urut.trim().isNotEmpty) params['urut'] = urut.trim();

    final response = await _send(
      () => _httpClient.get(
        _uri('koleksi/', queryParameters: params),
        headers: _headers(includeAuth: true, tokenOverride: token),
      ),
    );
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
  Future<Tanaman> fetchTanamanDetail(int tanamanId, {String? token}) async {
    final response = await _send(
      () => _httpClient.get(
        _uri('koleksi/$tanamanId/'),
        headers: _headers(includeAuth: true, tokenOverride: token),
      ),
    );
    return _expectJsonObject<Tanaman>(response, Tanaman.fromJson);
  }

  /// Menambahkan tanaman baru ke koleksi pribadi (mendukung autofill `spesies_id`).
  Future<Tanaman> createTanaman(Tanaman draft, {String? token}) async {
    final response = await _send(
      () => _httpClient.post(
        _uri('koleksi/'),
        headers: _headers(
          includeAuth: true,
          hasJsonBody: true,
          tokenOverride: token,
        ),
        body: jsonEncode(draft.toPayloadJson()),
      ),
    );
    return _expectJsonObject<Tanaman>(response, Tanaman.fromJson);
  }

  /// Memperbarui data tanaman yang sudah ada melalui PUT atau PATCH.
  Future<Tanaman> updateTanaman(
    int tanamanId,
    Tanaman draft, {
    bool partial = false,
    String? token,
  }) async {
    final uri = _uri('koleksi/$tanamanId/');
    final headers = _headers(
      includeAuth: true,
      hasJsonBody: true,
      tokenOverride: token,
    );
    final body = jsonEncode(draft.toPayloadJson());

    final response = await _send(
      () => partial
          ? _httpClient.patch(uri, headers: headers, body: body)
          : _httpClient.put(uri, headers: headers, body: body),
    );
    return _expectJsonObject<Tanaman>(response, Tanaman.fromJson);
  }

  /// Menghapus tanaman dari koleksi pribadi pengguna.
  Future<void> deleteTanaman(int tanamanId, {String? token}) async {
    final response = await _send(
      () => _httpClient.delete(
        _uri('koleksi/$tanamanId/'),
        headers: _headers(includeAuth: true, tokenOverride: token),
      ),
    );
    if (response.statusCode == 204 ||
        (response.statusCode >= 200 && response.statusCode < 300)) {
      return;
    }
    throw _buildError(response, _decodeBody(response));
  }
}
