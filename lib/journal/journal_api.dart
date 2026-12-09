import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';

import 'models/journal_data.dart';

class JournalApi {
  JournalApi(this.session) : _sessionRevision = session.revision;

  final DjangoSession session;
  final int _sessionRevision;

  Future<dynamic> _request(
    String method,
    String path, {
    JournalData? data,
    Map<String, String>? query,
  }) async {
    if (session.revision != _sessionRevision) {
      throw const JournalException('Sesi masuk telah berubah.');
    }
    final uri = session.endpoint(path, queryParameters: query);
    final request = http.Request(method, uri);
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    final response = await session
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 204) return null;
    final payload = _responseJson(response);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        payload != null) {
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

  Uri photoUri(String photo) => session.baseUrl.resolve(photo);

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

String journalError(Object error) => switch (error) {
  JournalException(:final message) ||
  AccountApiException(:final message) => message,
  _ => 'Tidak dapat menghubungi server Floranity. Coba lagi.',
};
