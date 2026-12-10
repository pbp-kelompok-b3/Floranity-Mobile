import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SessionStore {
  Future<String?> read();
  Future<void> write(String sessionId);
  Future<void> delete();
}

/// Saves only the Django session ID, isolated by backend URL.
class SecureSessionStore implements SessionStore {
  SecureSessionStore(Uri baseUrl)
    : _key = 'floranity.django.session.v1:$baseUrl';

  final String _key;

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(storageNamespace: 'FloranitySession'),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  static SecureSessionStore? forMobile(Uri baseUrl) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return null;
    }
    return SecureSessionStore(baseUrl);
  }

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String sessionId) =>
      _storage.write(key: _key, value: sessionId);

  @override
  Future<void> delete() => _storage.delete(key: _key);
}
