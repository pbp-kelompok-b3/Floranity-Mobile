import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/profile.dart';
import 'django_session.dart';

class AccountApiException implements Exception {
  const AccountApiException(
    this.message, {
    this.statusCode,
    this.fields = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fields;

  bool get isUnauthenticated =>
      statusCode == 401 ||
      (statusCode == 403 &&
          DjangoSession.isMissingAuthentication(fields['detail']));

  @override
  String toString() => message;
}

class AccountApi {
  const AccountApi(this.session);

  final DjangoSession session;

  Future<Profile> login(String username, String password) async {
    await _request('POST', 'login/', {
      'username': username,
      'password': password,
    });
    return me(); // Confirm Django received the session cookie before signing in.
  }

  Future<void> register(
    String username,
    String password,
    String confirmation,
  ) async {
    await _request('POST', 'register/', {
      'username': username,
      'password1': password,
      'password2': confirmation,
    });
  }

  Future<Profile> me() => _profile(_request('GET', 'me/'));

  Future<Profile> publicProfile(int userId) =>
      _profile(_request('GET', 'profiles/$userId/'));

  Future<void> logout() async => _request('POST', 'logout/');

  Future<void> deleteAccount(String confirmation) async =>
      _request('DELETE', 'me/', {'confirmation': confirmation});

  Future<Profile> updateProfile({
    required String displayName,
    required String bio,
    required bool removePhoto,
    Uint8List? photo,
    String? filename,
  }) {
    final request = http.MultipartRequest(
      'PATCH',
      session.endpoint('akun/me/'),
    );
    request.fields.addAll({
      'display_name': displayName,
      'bio': bio,
      'remove_photo': '$removePhoto',
    });
    if (photo != null) {
      request.files.add(
        http.MultipartFile.fromBytes('photo', photo, filename: filename),
      );
    }
    return _profile(_send(request));
  }

  Future<Profile> _profile(Future<Map<String, dynamic>> data) async {
    final json = await data;
    try {
      return Profile.fromJson(json);
    } on FormatException {
      throw const AccountApiException('Data profil tidak dapat dibaca.');
    } on TypeError {
      throw const AccountApiException('Data profil tidak dapat dibaca.');
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, [
    Map<String, String>? body,
  ]) {
    final request = http.Request(method, session.endpoint('akun/$path'));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _send(request);
  }

  Future<Map<String, dynamic>> _send(http.BaseRequest request) async {
    try {
      final response = await session
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      final status = response.statusCode;
      if (status == 204) return {};
      Map<String, dynamic>? data;
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) data = decoded;
      } on FormatException {
        // A gateway can return HTML instead of the Django API error.
      }
      if (status >= 200 && status < 300 && data != null) return data;
      final fields = <String, String>{
        if (status < 500 && data != null)
          for (final entry in data.entries)
            entry.key: entry.value is List
                ? (entry.value as List).join(' ')
                : entry.value.toString(),
      };
      throw AccountApiException(
        fields.isEmpty
            ? 'Permintaan ke layanan akun gagal ($status). Coba lagi.'
            : fields.values.join('\n'),
        statusCode: status,
        fields: fields,
      );
    } on TimeoutException {
      throw const AccountApiException('Koneksi terlalu lama. Coba lagi.');
    } on http.ClientException {
      throw const AccountApiException(
        'Tidak dapat terhubung ke layanan akun. Coba lagi.',
      );
    }
  }
}
