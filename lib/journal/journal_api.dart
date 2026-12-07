import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models/journal_data.dart';

class JournalApi {
  static const baseUrl = String.fromEnvironment('FLORANITY_BASE_URL');

  JournalApi({http.Client? client}) : _client = client ?? http.Client();

  static final _apiBase = _parseApiBase();
  final http.Client _client;
  final _cookies = <String, String>{};
  String? _csrf;
  bool get signedIn => _cookies.containsKey('sessionid');

  static Uri _parseApiBase() {
    final uri = Uri.tryParse(baseUrl.trim());
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty) {
      throw const JournalException(
        'Atur FLORANITY_BASE_URL ke alamat API yang valid di config_dev.json.',
      );
    }
    final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
    return uri.replace(
      path: path.endsWith('/api/v1') ? '$path/' : '$path/api/v1/',
    );
  }

  void close() => _client.close();

  void _clearSession() {
    _cookies.clear();
    _csrf = null;
  }

  Future<dynamic> _request(
    String method,
    String path, {
    JournalData? data,
    Map<String, String>? query,
  }) async {
    final uri = _apiBase.resolve(path).replace(queryParameters: query);
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (_cookies.isNotEmpty) {
      request.headers['Cookie'] = _cookies.entries
          .map((entry) => '${entry.key}=${entry.value}')
          .join('; ');
    }
    if (method != 'GET') {
      request.headers['X-CSRFToken'] = _csrf ?? '';
      request.headers['Referer'] = _apiBase.toString();
    }
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 20));
    for (final match in RegExp(
      r'(?:^|,\s*)(sessionid|csrftoken)=([^;,]*)',
    ).allMatches(response.headers['set-cookie'] ?? '')) {
      if (match[2]!.isEmpty) {
        _cookies.remove(match[1]);
      } else {
        _cookies[match[1]!] = match[2]!;
      }
    }
    if (response.isRedirect ||
        {301, 302, 303, 307, 308}.contains(response.statusCode)) {
      throw const JournalException(
        'Alamat API dialihkan. Atur FLORANITY_BASE_URL ke alamat server API.',
      );
    }
    final payload = _responseJson(response);
    if (response.statusCode == 204) return null;
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        payload != null) {
      return payload;
    }
    if (response.statusCode == 401 ||
        (response.statusCode == 403 &&
            payload is Map &&
            payload['detail'] ==
                'Authentication credentials were not provided.')) {
      _clearSession();
      throw const JournalException(
        'Silakan masuk kembali untuk membuka jurnal.',
      );
    }
    throw JournalException(switch (payload) {
      {'detail': final String detail} => detail,
      Map map =>
        map.values
            .expand((value) => value is List ? value : [value])
            .join('\n'),
      _ => 'Permintaan gagal (${response.statusCode}).',
    });
  }

  Object? _responseJson(http.Response response) {
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (!contentType.contains('application/json') ||
        response.bodyBytes.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw JournalException(
        'Respons API tidak valid (${response.statusCode}).',
      );
    }
  }

  Uri photoUri(String photo) => _apiBase.resolve('../../').resolve(photo);

  Future<void> _refreshCsrf() async {
    final result = await _request('GET', 'akun/csrf/') as JournalData;
    final token = result['csrfToken'];
    if (token is! String ||
        token.isEmpty ||
        !_cookies.containsKey('csrftoken')) {
      throw const JournalException('Token CSRF tidak diterima dari server.');
    }
    _csrf = token;
  }

  Future<void> login(String username, String password) async {
    _clearSession();
    try {
      await _refreshCsrf();
      await _request(
        'POST',
        'akun/login/',
        data: {'username': username, 'password': password},
      );
      if (!signedIn) {
        throw const JournalException('Sesi masuk tidak diterima dari server.');
      }
      await _refreshCsrf();
      await _request('GET', 'akun/me/');
    } catch (_) {
      _clearSession();
      rethrow;
    }
  }

  Future<void> logout() async {
    await _request('POST', 'akun/logout/');
    _clearSession();
  }

  Future<JournalData> choices() async =>
      await _request('GET', 'journal/choices/') as JournalData;

  Future<List<JournalData>> plants() async =>
      (await _request('GET', 'koleksi/') as List).cast<JournalData>();

  Future<List<JournalData>> logs(Map<String, String> query) async =>
      (await _request('GET', 'journal/', query: query) as List)
          .cast<JournalData>();

  Future<void> save(String? id, JournalData data) async {
    await _request(
      id == null ? 'POST' : 'PATCH',
      id == null ? 'journal/' : 'journal/$id/',
      data: data,
    );
  }

  Future<void> delete(String id) async {
    await _request('DELETE', 'journal/$id/');
  }
}

class JournalException implements Exception {
  const JournalException(this.message);
  final String message;
}

String journalError(Object error) => error is JournalException
    ? error.message
    : 'Tidak dapat menghubungi server Floranity. Coba lagi.';
