import 'dart:convert';

import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _profile = {
  'user_id': 7,
  'display_name': 'Pencinta pakis',
  'bio': '',
  'avatar_url': null,
  'initials': 'P',
  'joined_at': '2026-11-25T19:00:00+07:00',
  'username': 'pakis',
};

http.Response _json(
  Object payload, {
  int status = 200,
  Map<String, String> headers = const {},
}) => http.Response(
  jsonEncode(payload),
  status,
  headers: {'content-type': 'application/json', ...headers},
);

AccountController _account(
  Future<http.Response> Function(http.Request) handler,
) {
  final session = DjangoSession(
    baseUrl: 'https://floranity.test',
    client: MockClient(handler),
  );
  final account = AccountController(AccountApi(session));
  addTearDown(account.dispose);
  return account;
}

void main() {
  test('registration can retry after an anonymous CSRF rejection', () async {
    var csrfReads = 0;
    var attempts = 0;
    final account = _account((request) async {
      if (request.url.path.endsWith('/csrf/')) {
        csrfReads++;
        return _json({'csrfToken': 'csrf-$csrfReads'});
      }

      expect(request.url.path, '/api/v1/akun/register/');
      attempts++;
      if (attempts == 1) {
        return _json({
          'detail': 'CSRF Failed: CSRF token incorrect.',
        }, status: 403);
      }
      expect(request.headers['X-CSRFToken'], 'csrf-2');
      return _json(_profile, status: 201);
    });

    Future<void> register() =>
        account.register('pakis', 'Password-123', 'Password-123');
    await expectLater(register(), throwsA(isA<AccountApiException>()));
    expect(attempts, 1, reason: 'Do not replay a failed write automatically');
    await register();
    expect(csrfReads, 2);
    expect(account.profile, isNull);
  });

  test('login clears cookies left by an invalid profile response', () async {
    var loginAttempts = 0;
    final account = _account((request) async {
      if (request.url.path.endsWith('/csrf/')) {
        return _json({'csrfToken': 'fresh-csrf'});
      }

      if (request.url.path.endsWith('/me/')) {
        return _json(
          loginAttempts == 1
              ? {'display_name': 'Profil belum lengkap'}
              : _profile,
        );
      }

      expect(request.url.path, '/api/v1/akun/login/');
      expect(request.headers['Cookie'] ?? '', isNot(contains('sessionid=')));
      loginAttempts++;
      return _json(
        _profile,
        headers: {'set-cookie': 'sessionid=session-$loginAttempts; HttpOnly'},
      );
    });

    await expectLater(
      account.login('pakis', 'Password-123'),
      throwsA(isA<AccountApiException>()),
    );
    expect(account.profile, isNull);
    await account.login('pakis', 'Password-123');
    expect(account.profile?.username, 'pakis');
  });

  test(
    'a successful login response without a usable session stays signed out',
    () async {
      final account = _account(
        (request) async => switch (request.url.path) {
          '/api/v1/akun/csrf/' => _json({'csrfToken': 'fresh-csrf'}),
          '/api/v1/akun/login/' => _json(_profile),
          '/api/v1/akun/me/' => _json({
            'detail': 'Data autentikasi tidak diberikan.',
          }, status: 403),
          _ => throw StateError('Unexpected request: ${request.url}'),
        },
      );

      await expectLater(
        account.login('pakis', 'Password-123'),
        throwsA(
          isA<AccountApiException>().having(
            (error) => error.statusCode,
            'status',
            403,
          ),
        ),
      );
      expect(account.profile, isNull);
      expect(account.busy, isFalse);
    },
  );

  test(
    'localized expired session response clears private account state',
    () async {
      var privateReads = 0;
      final account = _account((request) async {
        if (request.url.path.endsWith('/csrf/')) {
          return _json({'csrfToken': 'fresh-csrf'});
        }
        if (request.url.path.endsWith('/login/')) {
          return _json(
            _profile,
            headers: {'set-cookie': 'sessionid=previous-session; HttpOnly'},
          );
        }
        if (request.url.path.endsWith('/me/')) {
          if (++privateReads == 1) return _json(_profile);
          return _json({
            'detail': 'Data autentikasi tidak diberikan.',
          }, status: 403);
        }
        expect(request.headers['Cookie'] ?? '', isNot(contains('sessionid=')));
        return _json(_profile);
      });

      await account.login('pakis', 'Password-123');
      await expectLater(
        account.refreshProfile(),
        throwsA(isA<AccountApiException>()),
      );
      expect(account.profile, isNull);
      expect(account.sessionNotice, contains('Sesi masuk berakhir'));
      expect(await account.api.publicProfile(7), isNotNull);
    },
  );

  test(
    'logout clears local state when the backend cannot be reached',
    () async {
      final account = _account((request) async {
        if (request.url.path.endsWith('/csrf/')) {
          return _json({'csrfToken': 'fresh-csrf'});
        }
        if (request.url.path.endsWith('/login/')) {
          return _json(
            _profile,
            headers: {'set-cookie': 'sessionid=previous-session; HttpOnly'},
          );
        }
        if (request.url.path.endsWith('/me/')) return _json(_profile);
        if (request.url.path.endsWith('/logout/')) {
          if (!kIsWeb) {
            expect(
              request.headers['Cookie'],
              contains('sessionid=previous-session'),
            );
          }
          throw http.ClientException('Connection unavailable');
        }
        expect(request.headers['Cookie'] ?? '', isNot(contains('sessionid=')));
        return _json(_profile);
      });

      await account.login('pakis', 'Password-123');
      await expectLater(account.logout(), throwsA(isA<AccountApiException>()));
      expect(account.profile, isNull);
      expect(await account.api.publicProfile(7), isNotNull);
    },
  );
}
