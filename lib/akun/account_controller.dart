import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models/profile.dart';
import 'services/account_api.dart';
import 'services/session_store.dart';

class AccountController extends ChangeNotifier {
  AccountController(
    this.api, {
    this._sessionStore,
    this._restoreBrowserSession = false,
  }) {
    api.session.onSessionExpired = () {
      clearSession('Sesi masuk berakhir. Silakan masuk kembali.');
    };
  }

  final AccountApi api;
  final SessionStore? _sessionStore;
  final bool _restoreBrowserSession;
  Future<void> _storageQueue = Future.value();
  Profile? _profile;
  bool _busy = false;
  bool _restoring = false;
  bool _disposed = false;
  String? _sessionNotice;
  String? _restoreError;

  Profile? get profile => _profile;
  bool get busy => _busy || _restoring;
  bool get restoring => _restoring;
  String? get sessionNotice => _sessionNotice;
  String? get restoreError => _restoreError;

  // A new login must wait for any pending deletion of the previous session.
  Future<T> _withStorage<T>(Future<T> Function() operation) {
    final result = _storageQueue.then((_) async {
      try {
        return await operation();
      } on Exception {
        throw const AccountApiException(
          'Penyimpanan sesi tidak dapat diakses. Coba lagi.',
        );
      }
    });
    _storageQueue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _forgetStoredSession() async {
    final store = _sessionStore;
    if (store != null) await _withStorage(store.delete);
  }

  Future<void> _forgetRevokedSession() async {
    try {
      await _forgetStoredSession();
    } on AccountApiException {
      // Django has already rejected or revoked this session.
    }
  }

  Future<void> restoreSession() async {
    final store = _sessionStore;
    if (busy ||
        _disposed ||
        _profile != null ||
        (store == null && !_restoreBrowserSession)) {
      return;
    }
    _restoring = true;
    _restoreError = null;
    _sessionNotice = null;
    notifyListeners();

    try {
      if (store != null) {
        final id = await _withStorage(store.read);
        if (_disposed || id == null) return;
        if (!api.session.restoreSessionId(id)) {
          await _forgetStoredSession();
          return;
        }
      }
      final profile = await api.me();
      if (_disposed) return;
      _profile = profile;
      api.session.markSignedIn();
    } on AccountApiException catch (error) {
      api.session.clear();
      if (error.isUnauthenticated) {
        if (store != null) {
          _sessionNotice = 'Sesi masuk berakhir. Silakan masuk kembali.';
        }
        await _forgetRevokedSession();
      } else {
        // Preserve the stored ID on temporary failures for a later retry.
        _restoreError = error.message;
      }
    } finally {
      _restoring = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) {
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
      final profile = await api.login(username.trim(), password);
      final store = _sessionStore;
      if (store != null) {
        final sessionId = api.session.sessionId;
        if (sessionId == null) {
          throw const AccountApiException('Sesi login tidak dapat disimpan.');
        }
        await _withStorage(() => store.write(sessionId));
      }
      if (_disposed) return;
      _profile = profile;
      _restoreError = null;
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
    _clearMemory();
    await _forgetRevokedSession();
  });

  Future<void> logout() => _run(() async {
    // Remove the local credential before revocation so an offline logout
    // cannot restore the same session when the app next starts.
    await _forgetStoredSession();
    try {
      await api.logout();
    } finally {
      _clearMemory();
    }
  });

  void clearSession([String? message]) {
    unawaited(_forgetRevokedSession());
    _clearMemory(message);
  }

  void _clearMemory([String? message]) {
    api.session.clear();
    _profile = null;
    _restoreError = null;
    _sessionNotice = message;
    if (!busy && !_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    api.session.onSessionExpired = null;
    api.session.close();
    super.dispose();
  }
}
