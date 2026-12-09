import 'dart:convert';

import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:http/http.dart' as http;

import 'models/journal_data.dart';

class JournalApi {
  JournalApi(this._session) : _sessionRevision = _session.revision;

  final DjangoSession _session;
  final int _sessionRevision;

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, Object?>? data,
    Map<String, String>? query,
  }) async {
    _checkSession();
    final request = http.Request(
      method,
      _session.endpoint(path, queryParameters: query),
    );
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    final response = await _session
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 20));
    _checkSession();
    if (response.statusCode == 204) return null;

    final payload = _responseJson(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return payload;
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

  void _checkSession() {
    if (_session.revision != _sessionRevision) {
      throw const JournalException('Sesi masuk telah berubah.');
    }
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

  Uri photoUri(String photo) => _session.baseUrl.resolve(photo);

  Future<JournalChoices> choices() async {
    final payload = await _request('GET', 'journal/choices/');
    return _parse(
      () => JournalChoices.fromJson(payload as Map<String, dynamic>),
    );
  }

  Future<List<JournalEntry>> logs(Map<String, String> query) async {
    final payload = await _request('GET', 'journal/', query: query);
    return _parse(
      () => [
        for (final item in payload as List<dynamic>)
          JournalEntry.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException {
      throw const JournalException('Data jurnal dari server tidak valid.');
    } on TypeError {
      throw const JournalException('Data jurnal dari server tidak valid.');
    }
  }

  Future<void> save(String? id, Map<String, Object?> data) async {
    final payload = await _request(
      id == null ? 'POST' : 'PATCH',
      id == null ? 'journal/' : 'journal/$id/',
      data: data,
    );
    if (payload is! Map<String, dynamic>) {
      throw const JournalException(
        'Server belum mengonfirmasi penyimpanan catatan.',
      );
    }
  }

  Future<void> delete(String id) async {
    await _request('DELETE', 'journal/$id/');
  }
}

class JournalException implements Exception {
  const JournalException(this.message);

  final String message;
}

String journalError(Object error) => switch (error) {
  JournalException(:final message) ||
  KoleksiApiException(:final message) => message,
  _ => 'Tidak dapat menghubungi server Floranity. Coba lagi.',
};
