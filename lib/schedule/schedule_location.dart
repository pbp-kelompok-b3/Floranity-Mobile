import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'schedule_api.dart';

typedef ScheduleCoordinates = ({double latitude, double longitude});

/// One foreground fix per refresh, without background location tracking.
class ScheduleLocation {
  Future<ScheduleCoordinates> current({bool requestPermission = false}) async {
    // Browser permission prompts are initiated only by the explicit opt-in.
    // Some browsers lack the Permissions API; getCurrentPosition still works.
    if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
      throw const ScheduleException(
        'Aktifkan layanan lokasi atau masukkan kota secara manual.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied &&
        requestPermission &&
        !kIsWeb) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever ||
        (permission == LocationPermission.denied &&
            !(kIsWeb && requestPermission))) {
      throw const ScheduleException(
        'Izin lokasi belum diberikan. Aktifkan izin di pengaturan atau gunakan kota manual.',
      );
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return (latitude: position.latitude, longitude: position.longitude);
    } on TimeoutException {
      throw const ScheduleException(
        'Lokasi belum ditemukan. Coba lagi atau masukkan kota manual.',
      );
    } catch (_) {
      throw const ScheduleException(
        'Lokasi tidak tersedia. Periksa izin lokasi atau gunakan kota manual.',
      );
    }
  }
}
