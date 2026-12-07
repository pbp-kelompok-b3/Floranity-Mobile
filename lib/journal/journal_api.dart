import 'dart:convert';

import 'package:http/http.dart' as http;

typedef JournalData = Map<String, dynamic>;

class JournalApi {
  static const baseUrl = String.fromEnvironment(
    'FLORANITY_BASE_URL',
    defaultValue: 'https://pws.cs.ui.ac.id/rama.sanjaya/floranity',
  );

  final _client = http.Client();
  final _cookies = <String, String>{};
  String? _csrf;
  bool get signedIn => _cookies.containsKey('sessionid');

  void close() => _client.close();

  Future<dynamic> _request(
    String method,
    String path, {
    JournalData? data,
    Map<String, String>? query,
  }) async {
    final base = baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/api/v1/$path').replace(queryParameters: query);
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (_cookies.isNotEmpty) {
      request.headers['Cookie'] = _cookies.entries
          .map((entry) => '${entry.key}=${entry.value}')
          .join('; ');
    }
    if (method != 'GET') {
      request.headers['X-CSRFToken'] = _csrf ?? '';
      request.headers['Referer'] = '$base/';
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
    final payload =
        (response.headers['content-type'] ?? '').contains('application/json') &&
            response.bodyBytes.isNotEmpty
        ? jsonDecode(utf8.decode(response.bodyBytes))
        : null;
    if (response.statusCode == 204) return null;
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        payload != null) {
      return payload;
    }
    if ((response.statusCode == 401 || response.statusCode == 403) &&
        !path.startsWith('akun/')) {
      _cookies.clear();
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

  Future<void> _refreshCsrf() async {
    final result = await _request('GET', 'akun/csrf/') as JournalData;
    _csrf = result['csrfToken'] as String;
  }

  Future<void> login(String username, String password) async {
    _cookies.clear();
    try {
      await _refreshCsrf();
      await _request(
        'POST',
        'akun/login/',
        data: {'username': username, 'password': password},
      );
      await _refreshCsrf();
      if (!signedIn) {
        throw const JournalException('Sesi masuk tidak diterima dari server.');
      }
    } catch (_) {
      _cookies.clear();
      rethrow;
    }
  }

  Future<void> logout() async {
    await _request('POST', 'akun/logout/');
    _cookies.clear();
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
