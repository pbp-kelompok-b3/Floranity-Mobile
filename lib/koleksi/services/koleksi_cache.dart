import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/models/katalog_response.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';

/// Cache lokal berbasis `SharedPreferences` untuk koleksi pribadi dan katalog
/// agar data terakhir tetap tersedia saat offline atau jaringan gagal.
class KoleksiCache {
  KoleksiCache({
    Future<SharedPreferences> Function()? preferencesProvider,
    this.accountScope,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const String _koleksiKey = 'floranity_koleksi_cache_v1';
  static const String _katalogKey = 'floranity_katalog_cache_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;
  final String? Function()? accountScope;

  String? _privateKey(String prefix, [String? accountOverride]) {
    final scope = accountScope;
    if (scope == null) return prefix;
    final account = accountOverride ?? scope();
    return account == null ? null : '$prefix:$account';
  }

  Future<SharedPreferences?> _safePrefs() async {
    try {
      return await _preferencesProvider();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveKoleksi(List<Tanaman> items) async {
    final key = _privateKey(_koleksiKey);
    if (key == null) return;
    final prefs = await _safePrefs();
    if (prefs == null) return;
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.setString(key, encoded);
  }

  Future<List<Tanaman>> loadKoleksi() async {
    final key = _privateKey(_koleksiKey);
    if (key == null) return const <Tanaman>[];
    final prefs = await _safePrefs();
    if (prefs == null) return const <Tanaman>[];
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return const <Tanaman>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const <Tanaman>[];
      }
      return decoded
          .map(
            (item) => Tanaman.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false);
    } catch (_) {
      return const <Tanaman>[];
    }
  }

  Future<void> clearKoleksi({String? accountScopeOverride}) async {
    final key = _privateKey(_koleksiKey, accountScopeOverride);
    if (key == null) return;
    final prefs = await _safePrefs();
    if (prefs == null) return;
    await prefs.remove(key);
  }

  Future<void> saveKatalog(KatalogListResponse response) async {
    final prefs = await _safePrefs();
    if (prefs == null) return;
    await prefs.setString(_katalogKey, jsonEncode(response.toJson()));
  }

  Future<KatalogListResponse?> loadKatalog() async {
    final prefs = await _safePrefs();
    if (prefs == null) return null;
    final raw = prefs.getString(_katalogKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      return KatalogListResponse.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }
}
