import 'package:flutter/foundation.dart';

import 'models/profile.dart';
import 'services/account_api.dart';

class AccountController extends ChangeNotifier {
  AccountController(this.api) {
    api.session.onSessionExpired = () {
      clearSession('Sesi masuk berakhir. Silakan masuk kembali.');
    };
  }

  final AccountApi api;
  Profile? _profile;
  bool _busy = false;
  bool _disposed = false;
  String? _sessionNotice;

  Profile? get profile => _profile;
  bool get busy => _busy;
  String? get sessionNotice => _sessionNotice;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      throw const AccountApiException('Tunggu proses akun selesai.');
    }
    _sessionNotice = null;
    _busy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> login(String username, String password) => _run(() async {
    try {
      _profile = await api.login(username.trim(), password);
      api.session.markSignedIn();
    } on AccountApiException {
      if (_profile == null) api.session.clear();
      rethrow;
    }
  });

  Future<void> register(
    String username,
    String password,
    String confirmation,
  ) => _run(() => api.register(username.trim(), password, confirmation));

  Future<void> refreshProfile() => _run(() async {
    _profile = await api.me();
    api.session.markSignedIn();
  });

  Future<void> updateProfile({
    required String displayName,
    required String bio,
    required bool removePhoto,
    Uint8List? photo,
    String? filename,
  }) => _run(() async {
    _profile = await api.updateProfile(
      displayName: displayName,
      bio: bio,
      removePhoto: removePhoto,
      photo: photo,
      filename: filename,
    );
  });

  Future<void> deleteAccount(String confirmation) => _run(() async {
    await api.deleteAccount(confirmation);
    clearSession();
  });

  Future<void> logout() => _run(() async {
    try {
      await api.logout();
    } finally {
      clearSession();
    }
  });

  void clearSession([String? message]) {
    api.session.clear();
    _profile = null;
    _sessionNotice = message;
    if (!_busy && !_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    api.session.onSessionExpired = null;
    api.session.close();
    super.dispose();
  }
}
