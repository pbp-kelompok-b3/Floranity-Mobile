import 'dart:async';
import 'dart:convert';

import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/akun/services/session_store.dart';
import 'package:floranity_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _profile = {
  'user_id': 42,
  'display_name': 'Pakis',
  'bio': '',
  'avatar_url': null,
  'initials': 'P',
  'joined_at': '2026-11-25T12:00:00+07:00',
  'username': 'pakis',
};

http.Response _json(Object data, [int status = 200]) =>
    http.Response(jsonEncode(data), status);

class _Store implements SessionStore {
  _Store([this.id]);

  String? id;
  bool failRead = false;
  bool failWrite = false;
  bool failDelete = false;
  Completer<void>? deleteGate;

  @override
  Future<String?> read() async {
    if (failRead) throw Exception('storage read failed');
    return id;
  }

  @override
  Future<void> write(String sessionId) async {
    if (failWrite) throw Exception('storage write failed');
    id = sessionId;
  }

  @override
  Future<void> delete() async {
    if (failDelete) throw Exception('storage delete failed');
    await deleteGate?.future;
    id = null;
  }
}

AccountController _controller(
  SessionStore? store,
  FutureOr<http.Response> Function(http.Request) respond, {
  bool restoreBrowserSession = false,
}) => AccountController(
  AccountApi(
    DjangoSession(
      baseUrl: 'https://floranity.test',
      client: MockClient((request) async => respond(request)),
    ),
  ),
  sessionStore: store,
  restoreBrowserSession: restoreBrowserSession,
);

enum _RestoreResponse {
  authenticated,
  unauthorized,
  expiredIndonesian,
  expiredEnglish,
  forbidden,
  serverError,
  invalidProfile,
  offline;

  bool get denied =>
      this == unauthorized ||
      this == expiredIndonesian ||
      this == expiredEnglish;

  http.Response respond() => switch (this) {
    authenticated => _json(_profile),
    unauthorized => _json({}, 401),
    expiredIndonesian => _json({
      'detail': 'Data autentikasi tidak diberikan.',
    }, 403),
    expiredEnglish => _json({
      'detail': 'Authentication credentials were not provided.',
    }, 403),
    forbidden => _json({'detail': 'Akses ditolak.'}, 403),
    serverError => _json({}, 503),
    invalidProfile => _json({'display_name': 'Pakis'}),
    offline => throw http.ClientException('offline'),
  };
}

class _Django {
  bool online = true;
  int loginCount = 0;
  final activeSessions = <String>{};

  http.Response respond(http.Request request) {
    if (!online) throw http.ClientException('offline');
    final id = RegExp(r'(?:^|; )sessionid=([^;]+)')
        .firstMatch(request.headers['Cookie'] ?? '')
        ?.group(1);
    final authorized = activeSessions.contains(id);
    switch ((request.method, request.url.path)) {
      case ('GET', '/api/v1/akun/csrf/'):
        return http.Response(
          '{"csrfToken":"masked-csrf"}',
          200,
          headers: {'set-cookie': 'csrftoken=csrf-secret'},
        );
      case ('POST', '/api/v1/akun/login/'):
        final issued = 'session-${++loginCount}';
        activeSessions.add(issued);
        return http.Response(
          jsonEncode(_profile),
          200,
          headers: {'set-cookie': 'sessionid=$issued; HttpOnly; Path=/'},
        );
      case ('GET', '/api/v1/akun/me/'):
        return authorized
            ? _json(_profile)
            : _RestoreResponse.expiredIndonesian.respond();
      case ('POST', '/api/v1/akun/logout/'):
      case ('DELETE', '/api/v1/akun/me/'):
        if (!authorized) return _RestoreResponse.expiredIndonesian.respond();
        activeSessions.remove(id);
        return http.Response('', 204);
      default:
        throw StateError(
          'Unexpected request: ${request.method} ${request.url}',
        );
    }
  }
}

enum _Action { login, restart, logout, delete, revoke, toggleNetwork }

Iterable<List<_Action>> _scenarios(int length) sync* {
  if (length == 0) {
    yield const [];
    return;
  }
  for (final prefix in _scenarios(length - 1)) {
    for (final action in _Action.values) {
      yield [...prefix, action];
    }
  }
}

Future<void> _ignoreAccountFailure(Future<void> action) async {
  try {
    await action;
  } on AccountApiException {
    // The model below checks what remains after each failed action.
  }
}

void main() {
  for (final saved in [null, '', 'bad; cookie', 'valid-session']) {
    for (final result in _RestoreResponse.values) {
      test('restore ${saved ?? 'absent'} with ${result.name}', () async {
        final store = _Store(saved);
        var requests = 0;
        final account = _controller(store, (request) {
          requests++;
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/akun/me/');
          expect(request.headers['Cookie'], 'sessionid=$saved');
          return result.respond();
        });
        addTearDown(account.dispose);

        await account.restoreSession();
        final attempted = saved == 'valid-session';
        expect(requests, attempted ? 1 : 0);
        expect(account.restoring, isFalse);
        expect(
          account.profile?.userId,
          attempted && result == _RestoreResponse.authenticated ? 42 : null,
        );
        expect(store.id, attempted && !result.denied ? saved : null);
        expect(
          account.restoreError != null,
          attempted &&
              !result.denied &&
              result != _RestoreResponse.authenticated,
        );
        expect(account.sessionNotice != null, attempted && result.denied);
        expect(
          account.api.session.sessionId,
          attempted && result == _RestoreResponse.authenticated ? saved : null,
        );
      });
    }
  }

  test(
    'same-origin browser sessions are validated across all backend responses',
    () async {
      for (final result in _RestoreResponse.values) {
        var requests = 0;
        final account = _controller(null, (_) {
          requests++;
          return result.respond();
        }, restoreBrowserSession: true);
        await account.restoreSession();
        expect(requests, 1);
        expect(
          account.profile != null,
          result == _RestoreResponse.authenticated,
        );
        expect(
          account.restoreError != null,
          !result.denied && result != _RestoreResponse.authenticated,
        );
        account.dispose();
      }
    },
  );

  testWidgets('the app restores its session before opening the account tab', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final profileResponse = Completer<http.Response>();
    var profileRequests = 0;
    final api = AccountApi(
      DjangoSession(
        baseUrl: 'https://floranity.test',
        client: MockClient((request) {
          if (request.url.path == '/api/v1/akun/me/') {
            profileRequests++;
            expectSync(request.headers['Cookie'], 'sessionid=stored-id');
            return profileResponse.future;
          }
          return Future.value(_json({'results': []}));
        }),
      ),
    );

    await tester.pumpWidget(
      MyApp(accountApi: api, sessionStore: _Store('stored-id')),
    );
    await tester.pumpAndSettle();
    expect(profileRequests, 1);

    await tester.tap(find.text('Buka Floranity'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Akun'));
    await tester.pump();
    expect(find.bySemanticsLabel('Memulihkan sesi'), findsOneWidget);
    expect(find.text('Kembali ke ruang tumbuhmu.'), findsNothing);

    profileResponse.complete(_json(_profile));
    await tester.pumpAndSettle();
    expect(find.text('Pakis'), findsOneWidget);
    expect(find.text('Edit profil'), findsOneWidget);
    expect(profileRequests, 1);
  });

  test('storage only shares credentials with the same backend URL', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final production = SecureSessionStore(Uri.parse('https://floranity.test'));
    final staging = SecureSessionStore(
      Uri.parse('https://staging.floranity.test'),
    );
    final dev = SecureSessionStore(Uri.parse('http://127.0.0.1:8000'));
    await production.write('production-session');
    expect(await staging.read(), isNull);
    expect(await dev.read(), isNull);
    await staging.write('staging-session');
    await production.delete();
    expect(await staging.read(), 'staging-session');
    expect(await production.read(), isNull);
  });

  test(
    'failed storage actions can be retried without reporting success',
    () async {
      final store = _Store()..failRead = true;
      final backend = _Django();
      final account = _controller(store, backend.respond);
      addTearDown(account.dispose);

      await account.restoreSession();
      expect(account.restoreError, isNotNull);
      store.failRead = false;
      await account.restoreSession();
      expect(account.restoreError, isNull);

      store.failWrite = true;
      await expectLater(
        account.login('pakis', 'test-password'),
        throwsA(isA<AccountApiException>()),
      );
      expect(account.profile, isNull);
      expect(account.api.session.sessionId, isNull);
      store.failWrite = false;
      await account.login('pakis', 'test-password');

      store.failDelete = true;
      await expectLater(account.logout(), throwsA(isA<AccountApiException>()));
      expect(account.profile?.userId, 42);
      expect(store.id, isNotNull);
      store.failDelete = false;
      await account.logout();
      expect(account.profile, isNull);
      expect(store.id, isNull);
    },
  );

  test(
    'a rejected account deletion keeps the current stored session',
    () async {
      final store = _Store();
      final backend = _Django();
      final account = _controller(store, (request) {
        if (request.method == 'DELETE') {
          return _json({
            'confirmation': ['Nama tampilan tidak cocok.'],
          }, 400);
        }
        return backend.respond(request);
      });
      addTearDown(account.dispose);
      await account.login('pakis', 'test-password');
      await expectLater(
        account.deleteAccount('nama salah'),
        throwsA(isA<AccountApiException>()),
      );
      expect(account.profile?.userId, 42);
      expect(store.id, 'session-1');
    },
  );

  test('a pending expiry cleanup cannot delete a new login', () async {
    final store = _Store();
    final backend = _Django();
    final account = _controller(store, backend.respond);
    addTearDown(account.dispose);
    await account.login('pakis', 'test-password');
    final deletion = store.deleteGate = Completer<void>();
    backend.activeSessions.clear();
    await expectLater(
      account.refreshProfile(),
      throwsA(isA<AccountApiException>()),
    );
    expect(account.profile, isNull);

    final relogin = account.login('pakis', 'test-password');
    await Future<void>.delayed(Duration.zero);
    expect(account.profile, isNull);
    deletion.complete();
    await relogin;
    expect(store.id, 'session-2');
    expect(account.profile?.userId, 42);
  });

  test('all 9,330 lifecycle sequences of one to five actions', () async {
    var cases = 0;
    for (var length = 1; length <= 5; length++) {
      for (final sequence in _scenarios(length)) {
        final store = _Store();
        final backend = _Django();
        var account = _controller(store, backend.respond);
        String? signedIn;
        String? remembered;
        var online = true;
        var serverValid = false;
        var waitingToRetry = false;
        var sessionsIssued = 0;
        try {
          for (final action in sequence) {
            switch (action) {
              case _Action.login:
                if (signedIn == null && !waitingToRetry) {
                  await _ignoreAccountFailure(
                    account.login('pakis', 'test-password'),
                  );
                  if (online) {
                    remembered = signedIn = 'session-${++sessionsIssued}';
                    serverValid = true;
                  }
                }
              case _Action.restart:
                account.dispose();
                account = _controller(store, backend.respond);
                await account.restoreSession();
                signedIn = online && serverValid ? remembered : null;
                waitingToRetry = !online && remembered != null;
                if (online && !serverValid) remembered = null;
              case _Action.logout:
                if (signedIn != null) {
                  await _ignoreAccountFailure(account.logout());
                  signedIn = remembered = null;
                  if (online) serverValid = false;
                }
              case _Action.delete:
                if (signedIn != null) {
                  await _ignoreAccountFailure(account.deleteAccount('Pakis'));
                  if (online) {
                    signedIn = remembered = null;
                    serverValid = false;
                  }
                }
              case _Action.revoke:
                backend.activeSessions.clear();
                serverValid = false;
                if (signedIn != null) {
                  await _ignoreAccountFailure(account.refreshProfile());
                  if (online) signedIn = remembered = null;
                }
              case _Action.toggleNetwork:
                backend.online = online = !online;
                if (online && waitingToRetry) {
                  await account.restoreSession();
                  waitingToRetry = false;
                  signedIn = serverValid ? remembered : null;
                  if (!serverValid) remembered = null;
                }
            }
            final context = '$sequence after $action';
            expect(
              account.profile?.userId,
              signedIn == null ? null : 42,
              reason: context,
            );
            expect(account.api.session.sessionId, signedIn, reason: context);
            expect(store.id, remembered, reason: context);
            expect(
              account.restoreError != null,
              waitingToRetry,
              reason: context,
            );
          }
          cases++;
        } finally {
          account.dispose();
        }
      }
    }
    expect(cases, 9330);
  }, timeout: const Timeout(Duration(seconds: 90)));
}
