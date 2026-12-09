import 'package:flutter/foundation.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';

/// State autentikasi berbasis DRF Token yang disimpan di `SharedPreferences`
/// untuk pemakaian mandiri, atau sesi Django bersama di navigasi utama.
class KoleksiAuthState extends ChangeNotifier {
  KoleksiAuthState({
    KoleksiApiClient? apiClient,
    this.cache,
    this.account,
    Future<SharedPreferences> Function()? preferencesProvider,
    String? initialToken,
    String? initialUsername,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance,
       _ownsClient = apiClient == null {
    _apiClient = apiClient ?? KoleksiApiClient(tokenProvider: () => _token);
    account?.addListener(notifyListeners);
    final trimmedToken = (initialToken ?? '').trim();
    if (trimmedToken.isNotEmpty) {
      _token = trimmedToken;
      final trimmedUser = (initialUsername ?? '').trim();
      _username = trimmedUser.isEmpty ? null : trimmedUser;
      _isInitialized = true;
    }
  }

  static const String tokenStorageKey = 'floranity_koleksi_auth_token_v1';
  static const String usernameStorageKey = 'floranity_koleksi_auth_username_v1';

  final KoleksiCache? cache;
  final AccountController? account;
  final Future<SharedPreferences> Function() _preferencesProvider;
  final bool _ownsClient;
  late final KoleksiApiClient _apiClient;

  String? _token;
  String? _username;
  bool _isBusy = false;
  bool _isInitialized = false;
  String? _errorMessage;

  String? get token => _token;
  String? get username => account?.profile?.username ?? _username;
  bool get isAuthenticated =>
      account != null ? account!.profile != null : (_token ?? '').isNotEmpty;
  bool get isBusy => account?.busy ?? _isBusy;
  bool get isInitialized => account != null || _isInitialized;
  String? get errorMessage => _errorMessage ?? account?.sessionNotice;

  /// Memulihkan sesi token dan username dari penyimpanan lokal.
  Future<void> restoreSession() async {
    if (account != null) return;
    try {
      final prefs = await _preferencesProvider();
      final savedToken = (prefs.getString(tokenStorageKey) ?? '').trim();
      final savedUsername = (prefs.getString(usernameStorageKey) ?? '').trim();
      _token = savedToken.isEmpty ? null : savedToken;
      _username = savedToken.isEmpty || savedUsername.isEmpty
          ? null
          : savedUsername;
    } catch (_) {
      // Abaikan jika penyimpanan lokal belum tersedia (mis. saat widget test).
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Melakukan login ke `/api/v1/auth/token/` dan menyimpan token secara lokal.
  Future<bool> login({
    required String username,
    required String password,
  }) async {
    final cleanUsername = username.trim();
    if (cleanUsername.isEmpty || password.isEmpty) {
      _errorMessage = 'Nama pengguna dan kata sandi wajib diisi.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (account != null) {
        await account!.login(cleanUsername, password);
        return true;
      }
      final newToken = await _apiClient.login(
        username: cleanUsername,
        password: password,
      );
      try {
        final prefs = await _preferencesProvider();
        await prefs.setString(tokenStorageKey, newToken);
        await prefs.setString(usernameStorageKey, cleanUsername);
      } catch (_) {
        // Tetap lanjutkan sesi di memori jika penyimpanan lokal tidak tersedia.
      }
      _token = newToken;
      _username = cleanUsername;
      _isInitialized = true;
      return true;
    } on AccountApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } on KoleksiApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Tidak dapat masuk saat ini. Coba lagi.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _clearLocalSession() async {
    _token = null;
    _username = null;
    try {
      final prefs = await _preferencesProvider();
      await prefs.remove(tokenStorageKey);
      await prefs.remove(usernameStorageKey);
      await cache?.clearKoleksi();
    } catch (_) {
      // Abaikan error plugin penyimpanan saat membersihkan sesi.
    }
  }

  /// Mencabut token di server (jika bisa dijangkau) dan membersihkan sesi lokal.
  Future<void> logout() async {
    if (account != null) {
      _errorMessage = null;
      await account!.logout();
      return;
    }
    final currentToken = _token;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if ((currentToken ?? '').isNotEmpty) {
        try {
          await _apiClient.logout(token: currentToken);
        } catch (_) {
          // Tetap bersihkan sesi lokal walau server gagal/offline.
        }
      }
      await _clearLocalSession();
      _isInitialized = true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Membersihkan sesi lokal saat server mengembalikan 401 Unauthorized.
  Future<void> handleUnauthorized([String? message]) async {
    if (account != null) {
      if (account!.profile != null) account!.clearSession(message);
      return;
    }
    await _clearLocalSession();
    _isInitialized = true;
    _errorMessage = message ?? 'Sesi masuk berakhir. Silakan masuk kembali.';
    notifyListeners();
  }

  /// Menghapus pesan error autentikasi yang sedang ditampilkan.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    account?.removeListener(notifyListeners);
    if (_ownsClient) {
      _apiClient.close();
    }
    super.dispose();
  }
}
