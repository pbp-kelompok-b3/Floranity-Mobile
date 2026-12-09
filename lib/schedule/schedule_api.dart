import 'dart:convert';

import 'package:http/http.dart' as http;

import '../akun/services/django_session.dart';

enum ScheduleStatus {
  planned('Terjadwal'),
  completed('Selesai'),
  dismissed('Diarsipkan');

  const ScheduleStatus(this.label);
  final String label;
}

class ScheduleEntry {
  const ScheduleEntry({
    required this.id,
    required this.plantId,
    required this.plantName,
    required this.species,
    required this.date,
    required this.status,
    required this.recommendation,
    this.rainfall,
    this.temperature,
  });
  factory ScheduleEntry.fromJson(Map<String, dynamic> json) => ScheduleEntry(
    id: json['id'] as int,
    plantId: json['plant'] as int,
    plantName: json['plant_name'] as String,
    species: json['plant_species'] as String,
    date: DateTime.parse(json['scheduled_for'] as String),
    status: ScheduleStatus.values.byName(json['status'] as String),
    recommendation: json['recommendation'] as String,
    rainfall: _decimal(json['rainfall_mm']),
    temperature: _decimal(json['temperature_max_c']),
  );
  final int id, plantId;
  final String plantName, species, recommendation;
  final DateTime date;
  final ScheduleStatus status;
  final double? rainfall, temperature;
  // DRF serializes DecimalField as strings by default.
  static double? _decimal(Object? value) => value == null
      ? null
      : value is num
      ? value.toDouble()
      : double.parse(value as String);
  bool canComplete(DateTime today) =>
      status == ScheduleStatus.planned &&
      !date.isAfter(DateTime(today.year, today.month, today.day));
}

class ScheduleException implements Exception {
  const ScheduleException(this.message);
  final String message;
}

String scheduleError(Object error) => error is ScheduleException
    ? error.message
    : 'Tidak dapat menghubungi server Floranity. Coba lagi.';

/// Uses the account session for cookies, CSRF and session expiry handling.
class ScheduleApi {
  ScheduleApi(this.session) : _revision = session.revision;
  final DjangoSession session;
  final int _revision;

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    if (_revision != session.revision) {
      throw const ScheduleException('Sesi masuk telah berubah.');
    }
    final request = http.Request(
      method,
      session.endpoint('schedule/$path', queryParameters: query),
    );
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await session
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 25));
    if (_revision != session.revision) {
      throw const ScheduleException('Sesi masuk telah berubah.');
    }
    Object? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      /* Gateway errors use the fallback below. */
    }
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data is Map<String, dynamic>) {
      return data;
    }
    throw ScheduleException(switch (response.statusCode) {
      401 || 403 => 'Sesi tidak tersedia. Buka Akun untuk masuk kembali.',
      429 => 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
      _ =>
        data is Map && data['detail'] is String
            ? data['detail'] as String
            : 'Permintaan gagal (${response.statusCode}). Coba lagi.',
    });
  }

  Future<List<ScheduleEntry>> load({
    int days = 7,
    String status = 'all',
  }) async {
    final data = await _request(
      'GET',
      '',
      query: {'days': '$days', 'status': status},
    );
    try {
      return (data['groups'] as List)
          .expand(
            (group) => (group['entries'] as List).map(
              (entry) => ScheduleEntry.fromJson(entry as Map<String, dynamic>),
            ),
          )
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    } catch (_) {
      throw const ScheduleException('Respons jadwal tidak valid. Coba lagi.');
    }
  }

  Future<String> synchronize(
    String city, {
    double? latitude,
    double? longitude,
  }) async {
    final value = city.trim();
    final coordinates = latitude != null && longitude != null;
    if ((latitude == null) != (longitude == null) ||
        (coordinates &&
            (!latitude.isFinite ||
                !longitude.isFinite ||
                latitude < -90 ||
                latitude > 90 ||
                longitude < -180 ||
                longitude > 180))) {
      throw const ScheduleException('Koordinat lokasi tidak valid.');
    }
    if ((!coordinates && value.isEmpty) ||
        value.length > 100 ||
        value.runes.any((r) => r < 32 || r == 127)) {
      throw const ScheduleException(
        'Masukkan nama kota yang valid (maks. 100 karakter).',
      );
    }
    final data = await _request(
      'POST',
      'synchronize/',
      body: {
        'city': value,
        if (coordinates) 'latitude': latitude,
        if (coordinates) 'longitude': longitude,
      },
    );
    return '${data['schedule_count']} jadwal disinkronkan. ${data['weather_message']}';
  }

  Future<({int updated, int future})> apply(
    String action,
    List<int> ids,
  ) async {
    if (!{'complete', 'dismiss', 'restore'}.contains(action) ||
        ids.isEmpty ||
        ids.length > 100 ||
        ids.any((id) => id < 1)) {
      throw const ScheduleException('Pilih 1–100 jadwal untuk diperbarui.');
    }
    final data = await _request(
      'POST',
      'bulk-action/',
      body: {'action': action, 'schedule_ids': ids.toSet().toList()},
    );
    return (
      updated: data['updated_count'] as int,
      future: data['future_count'] as int,
    );
  }
}
