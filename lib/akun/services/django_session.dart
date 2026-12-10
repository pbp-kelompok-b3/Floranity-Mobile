import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const floranityProductionUrl = 'https://rama-sanjaya-floranity.pws.cs.ui.ac.id';

String get floranityBaseUrl {
  const apiUrl = String.fromEnvironment('API_BASE_URL');
  const floranityUrl = String.fromEnvironment('FLORANITY_BASE_URL');
  final configured = apiUrl.trim().isNotEmpty
      ? apiUrl.trim()
      : floranityUrl.trim();
  final url = configured.isEmpty ? floranityProductionUrl : configured;
  return _normalizeBaseUrl(url);
}

String _normalizeBaseUrl(String url) =>
    url.trim().replaceFirst(RegExp(r'(?:/api/v1)?/*$'), '');

/// Shares the Django session and its CSRF token across authenticated modules.
class DjangoSession extends http.BaseClient {
  DjangoSession({String? baseUrl, http.Client? client})
    : baseUrl = Uri.parse(_normalizeBaseUrl(baseUrl ?? floranityBaseUrl)),
      _client = client ?? http.Client();

  final Uri baseUrl;
  final http.Client _client;
  final _cookies = <String, String>{};
  Future<String>? _pendingCsrf;
  String? _csrf;
  int _revision = 0;

  int get revision => _revision;
  String? get sessionId => _cookies['sessionid'];

  bool restoreSessionId(String id) {
    if (id.isEmpty || id.length > 256 || _invalidSessionId.hasMatch(id)) {
      return false;
    }
    _cookies['sessionid'] = id;
    return true;
  }

  static final _invalidSessionId = RegExp(r'[^a-zA-Z0-9_-]');

  static bool isMissingAuthentication(Object? detail) =>
      detail == 'Authentication credentials were not provided.' ||
      detail == 'Data autentikasi tidak diberikan.';

  VoidCallback? onSessionExpired;
  bool _authenticated = false;

  Uri endpoint(String path, {Map<String, String>? queryParameters}) {
    final uri = Uri.parse('$baseUrl/api/v1/$path');
    return queryParameters == null || queryParameters.isEmpty
        ? uri
        : uri.replace(queryParameters: queryParameters);
  }

  void markSignedIn() {
    _authenticated = true;
    _csrf = null; // Django rotates the CSRF secret at login.
  }

  void clear() {
    _revision++;
    _authenticated = false;
    _cookies.clear();
    _csrf = null;
    _pendingCsrf = null;
  }

  bool _sameServer(Uri url) =>
      url.scheme == baseUrl.scheme &&
      url.host == baseUrl.host &&
      url.port == baseUrl.port &&
      url.userInfo.isEmpty;

  Future<String> _fetchCsrf(int revision) async {
    final request = http.Request('GET', endpoint('akun/csrf/'));
    final response = await http.Response.fromStream(
      await _send(request, revision),
    ).timeout(const Duration(seconds: 12));
    try {
      final payload = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200 &&
          payload is Map<String, dynamic> &&
          payload['csrfToken'] is String &&
          (payload['csrfToken'] as String).isNotEmpty &&
          revision == _revision) {
        return _csrf = payload['csrfToken'] as String;
      }
    } on FormatException {
      // Show the same connection error for a non-JSON gateway response.
    }
    throw http.ClientException(
      'Sesi keamanan tidak dapat dimuat.',
      request.url,
    );
  }

  Future<String> _csrfToken(int revision) async {
    final cached = _csrf;
    if (cached != null) return cached;

    final pending = _pendingCsrf ??= _fetchCsrf(revision);
    try {
      return await pending;
    } finally {
      if (identical(_pendingCsrf, pending)) _pendingCsrf = null;
    }
  }

  Future<http.StreamedResponse> _send(
    http.BaseRequest request,
    int revision,
  ) async {
    request.followRedirects = false;
    request.headers.putIfAbsent('Accept', () => 'application/json');
    if (!kIsWeb && _cookies.isNotEmpty) {
      request.headers['Cookie'] = _cookies.entries
          .map((cookie) => '${cookie.key}=${cookie.value}')
          .join('; ');
    }
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 15));
    if (!kIsWeb && revision == _revision) {
      // IOClient joins Set-Cookie headers with commas. Ignore commas in Expires.
      final cookies = response.headers['set-cookie'] ?? '';
      for (final match in RegExp(
        r'(?:^|,\s*)(sessionid|csrftoken)=([^;,]*)',
      ).allMatches(cookies)) {
        final name = match.group(1)!;
        final value = match.group(2)!;
        if (value.isEmpty || value == '""') {
          _cookies.remove(name);
        } else {
          _cookies[name] = value;
        }
      }
    }
    return response;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final url = request.url;
    final local =
        kDebugMode &&
        url.scheme == 'http' &&
        {'localhost', '127.0.0.1', '10.0.2.2'}.contains(url.host);
    if (!_sameServer(url) || (url.scheme != 'https' && !local)) {
      throw http.ClientException('Alamat server Floranity tidak valid.', url);
    }

    final revision = _revision;
    if (!{'GET', 'HEAD', 'OPTIONS'}.contains(request.method)) {
      request.headers['X-CSRFToken'] = await _csrfToken(revision);
      if (revision != _revision) {
        throw http.ClientException('Sesi masuk telah berubah.', url);
      }
      if (!kIsWeb) request.headers['Referer'] = url.toString();
    }

    final response = await _send(request, revision);
    if (revision != _revision) {
      await response.stream.drain<void>();
      throw http.ClientException('Sesi masuk telah berubah.', url);
    }
    if (_authenticated && response.statusCode == 401) {
      onSessionExpired?.call();
    } else if (response.statusCode == 403) {
      final buffered = await http.Response.fromStream(response);
      if (revision == _revision) {
        try {
          final payload = jsonDecode(utf8.decode(buffered.bodyBytes));
          final detail = payload is Map ? payload['detail'] : null;
          if (detail is String && detail.startsWith('CSRF Failed:')) {
            _csrf = null;
          } else if (_authenticated && isMissingAuthentication(detail)) {
            onSessionExpired?.call();
          }
        } on FormatException {
          // Pass non-JSON errors to the caller.
        }
      }
      return http.StreamedResponse(
        Stream.value(buffered.bodyBytes),
        buffered.statusCode,
        headers: buffered.headers,
        request: response.request,
        contentLength: buffered.contentLength,
      );
    }
    return response;
  }

  @override
  void close() {
    clear();
    _client.close();
  }
}
