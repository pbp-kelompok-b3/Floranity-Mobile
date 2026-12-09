import 'package:flutter/foundation.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';

/// Konfigurasi URL API dan timeout untuk modul koleksi.
class KoleksiConfig {
  KoleksiConfig._();

  static const String _apiBaseUrlEnv = String.fromEnvironment('API_BASE_URL');
  static const String _floranityBaseUrlEnv = String.fromEnvironment(
    'FLORANITY_BASE_URL',
  );

  /// Batas waktu tunggu permintaan HTTP ke server API.
  static const Duration requestTimeout = Duration(seconds: 15);

  /// Jeda debounce pencarian pada kolom cari koleksi dan katalog.
  static const Duration searchDebounce = Duration(milliseconds: 300);

  /// Menentukan base URL API dari dart-define atau default lokal platform.
  static String resolveBaseUrl({
    String? apiBaseUrl,
    String? floranityBaseUrl,
    bool? isWeb,
    TargetPlatform? platform,
  }) {
    final primary = (apiBaseUrl ?? _apiBaseUrlEnv).trim();
    final secondary = (floranityBaseUrl ?? _floranityBaseUrlEnv).trim();
    var resolved = primary.isNotEmpty ? primary : secondary;

    if (resolved.isEmpty) {
      if (isWeb ?? kIsWeb) {
        resolved = 'http://localhost:8000';
      } else if ((platform ?? defaultTargetPlatform) ==
          TargetPlatform.android) {
        resolved = 'http://10.0.2.2:8000';
      } else {
        resolved = 'http://127.0.0.1:8000';
      }
    }

    resolved = resolved.replaceFirst(RegExp(r'/+$'), '');
    if (resolved.endsWith('/api/v1')) {
      resolved = resolved.substring(0, resolved.length - '/api/v1'.length);
    }
    return resolved;
  }

  /// Base URL server aktif tanpa akhiran `/api/v1`.
  static String get baseUrl => floranityBaseUrl;

  /// Membentuk URI lengkap menuju endpoint `/api/v1/<path>`.
  static Uri apiUri(
    String path, {
    Map<String, String>? queryParameters,
    String? baseUrlOverride,
  }) {
    final cleanPath = path.replaceFirst(RegExp(r'^/+'), '');
    final base = baseUrlOverride == null
        ? baseUrl
        : resolveBaseUrl(apiBaseUrl: baseUrlOverride);
    final uri = Uri.parse('$base/api/v1/$cleanPath');
    if (queryParameters != null && queryParameters.isNotEmpty) {
      return uri.replace(queryParameters: queryParameters);
    }
    return uri;
  }

  /// Mengubah path `/media/...` menjadi URL lengkap terhadap server API.
  static String resolveMediaUrl(String rawUrl, {String? baseUrlOverride}) {
    final cleaned = rawUrl.trim();
    if (cleaned.isEmpty) {
      return '';
    }
    if (cleaned.startsWith('/media/')) {
      final base = baseUrlOverride == null
          ? baseUrl
          : resolveBaseUrl(apiBaseUrl: baseUrlOverride);
      return '$base$cleaned';
    }
    return cleaned;
  }
}
