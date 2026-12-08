import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_auth_state.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_cache.dart';

void main() {
  const baseUrl = 'https://floranity.test';

  group('KoleksiAuthState', () {
    test(
      'restoreSession handles empty storage and saved credentials',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final emptyAuth = KoleksiAuthState(
          apiClient: KoleksiApiClient(
            httpClient: MockClient((_) async => http.Response('', 200)),
            baseUrlOverride: baseUrl,
          ),
        );

        await emptyAuth.restoreSession();
        expect(emptyAuth.isInitialized, isTrue);
        expect(emptyAuth.isAuthenticated, isFalse);
        expect(emptyAuth.token, isNull);
        expect(emptyAuth.username, isNull);

        SharedPreferences.setMockInitialValues(<String, Object>{
          KoleksiAuthState.tokenStorageKey: 'saved-token-1',
          KoleksiAuthState.usernameStorageKey: 'rama',
        });
        final savedAuth = KoleksiAuthState(
          apiClient: KoleksiApiClient(
            httpClient: MockClient((_) async => http.Response('', 200)),
            baseUrlOverride: baseUrl,
          ),
        );

        await savedAuth.restoreSession();
        expect(savedAuth.isInitialized, isTrue);
        expect(savedAuth.isAuthenticated, isTrue);
        expect(savedAuth.token, 'saved-token-1');
        expect(savedAuth.username, 'rama');
      },
    );

    test(
      'login validates empty fields locally without hitting network',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        var called = false;
        final auth = KoleksiAuthState(
          apiClient: KoleksiApiClient(
            httpClient: MockClient((_) async {
              called = true;
              return http.Response('', 200);
            }),
            baseUrlOverride: baseUrl,
          ),
        );

        final ok = await auth.login(username: '   ', password: '');
        expect(ok, isFalse);
        expect(called, isFalse);
        expect(auth.isAuthenticated, isFalse);
        expect(auth.errorMessage, isNotNull);
      },
    );

    test('login persists token on success and surfaces error on 400', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final apiClient = KoleksiApiClient(
        httpClient: MockClient((request) async {
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          if (payload['username'] == 'rama' &&
              payload['password'] == 'pass123') {
            return http.Response(jsonEncode({'token': 'token-xyz'}), 200);
          }
          return http.Response(
            jsonEncode({
              'non_field_errors': ['Kredensial tidak cocok.'],
            }),
            400,
          );
        }),
        baseUrlOverride: baseUrl,
      );

      final auth = KoleksiAuthState(apiClient: apiClient);

      final failed = await auth.login(username: 'rama', password: 'wrong');
      expect(failed, isFalse);
      expect(auth.isAuthenticated, isFalse);
      expect(auth.errorMessage, 'Kredensial tidak cocok.');

      auth.clearError();
      expect(auth.errorMessage, isNull);

      final ok = await auth.login(username: ' rama ', password: 'pass123');
      expect(ok, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.token, 'token-xyz');
      expect(auth.username, 'rama');
      expect(auth.errorMessage, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(KoleksiAuthState.tokenStorageKey), 'token-xyz');
      expect(prefs.getString(KoleksiAuthState.usernameStorageKey), 'rama');
    });

    test(
      'logout revokes token, clears cache, and succeeds even on server 500',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          KoleksiAuthState.tokenStorageKey: 'tok-logout',
          KoleksiAuthState.usernameStorageKey: 'rama',
        });
        final cache = KoleksiCache();
        await cache.saveKoleksi(const <Tanaman>[
          Tanaman(id: 1, namaPanggilan: 'Monstera meja'),
        ]);

        String? capturedAuthHeader;
        var serverStatus = 204;
        final apiClient = KoleksiApiClient(
          httpClient: MockClient((request) async {
            capturedAuthHeader = request.headers['Authorization'];
            return http.Response('', serverStatus);
          }),
          baseUrlOverride: baseUrl,
        );

        final auth = KoleksiAuthState(
          apiClient: apiClient,
          cache: cache,
          initialToken: 'tok-logout',
          initialUsername: 'rama',
        );

        await auth.logout();
        expect(capturedAuthHeader, 'Token tok-logout');
        expect(auth.isAuthenticated, isFalse);
        expect(auth.token, isNull);
        expect(await cache.loadKoleksi(), isEmpty);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(KoleksiAuthState.tokenStorageKey), isNull);

        serverStatus = 500;
        await cache.saveKoleksi(const <Tanaman>[
          Tanaman(id: 2, namaPanggilan: 'Basil dapur'),
        ]);
        final authOffline = KoleksiAuthState(
          apiClient: apiClient,
          cache: cache,
          initialToken: 'tok-500',
          initialUsername: 'rama',
        );
        await authOffline.logout();
        expect(authOffline.isAuthenticated, isFalse);
        expect(await cache.loadKoleksi(), isEmpty);
      },
    );

    test(
      'handleUnauthorized wipes session, clears cache, and sets message',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          KoleksiAuthState.tokenStorageKey: 'expired-token',
          KoleksiAuthState.usernameStorageKey: 'rama',
        });
        final cache = KoleksiCache();
        await cache.saveKoleksi(const <Tanaman>[
          Tanaman(id: 9, namaPanggilan: 'Kaktus mini'),
        ]);

        final auth = KoleksiAuthState(
          apiClient: KoleksiApiClient(
            httpClient: MockClient((_) async => http.Response('', 200)),
            baseUrlOverride: baseUrl,
          ),
          cache: cache,
          initialToken: 'expired-token',
          initialUsername: 'rama',
        );

        await auth.handleUnauthorized();
        expect(auth.isAuthenticated, isFalse);
        expect(auth.token, isNull);
        expect(auth.username, isNull);
        expect(
          auth.errorMessage,
          'Sesi masuk berakhir. Silakan masuk kembali.',
        );
        expect(await cache.loadKoleksi(), isEmpty);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(KoleksiAuthState.tokenStorageKey), isNull);
      },
    );
  });
}
