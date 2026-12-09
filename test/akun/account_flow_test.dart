import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/screens/auth_screen.dart';
import 'package:floranity_mobile/akun/screens/edit_profile_screen.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/journal/widgets/journal_form.dart';
import 'package:floranity_mobile/koleksi/widgets/tanaman_card.dart';
import 'package:floranity_mobile/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Akun uses one session for the profile, collection and journal', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 730);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    var signedIn = false;
    var csrf = 'guest-token';
    final profile = {
      'user_id': 12,
      'display_name': 'Pencinta pakis',
      'bio': 'Merawat pakis di rumah.',
      'avatar_url': null,
      'joined_at': '2026-11-25T19:00:00+07:00',
      'initials': 'P',
    };
    final requests = <String>[];
    final journalQueries = <Map<String, String>>[];
    final client = MockClient((request) async {
      final path = request.url.path;
      requests.add('${request.method} $path');
      http.Response json(
        Object payload, {
        Map<String, String> headers = const {},
      }) => http.Response(
        jsonEncode(payload),
        200,
        headers: {'content-type': 'application/json', ...headers},
      );

      if (path.endsWith('/csrf/')) {
        return json(
          {'csrfToken': csrf},
          headers: {'set-cookie': 'csrftoken=$csrf'},
        );
      }
      if (request.method != 'GET') {
        expectSync(request.headers['X-CSRFToken'], csrf);
        expectSync(request.headers['Cookie'], contains('csrftoken=$csrf'));
      }
      if (path.endsWith('/login/')) {
        expectSync(jsonDecode(request.body), {
          'username': 'pakis',
          'password': 'Password-123',
        });
        signedIn = true;
        csrf = 'member-token';
        return json(
          {...profile, 'username': 'pakis', 'email': 'pakis@example.test'},
          headers: {
            'set-cookie':
                'csrftoken=$csrf; Path=/, sessionid=member; HttpOnly; Path=/',
          },
        );
      }
      if (path.endsWith('/katalog/')) return json({'results': []});
      if (path.endsWith('/profiles/12/')) return json(profile);

      expectSync(signedIn, isTrue, reason: path);
      expectSync(request.headers['Cookie'], contains('sessionid=member'));
      if (path.endsWith('/me/')) {
        return json({
          ...profile,
          'username': 'pakis',
          'email': 'pakis@example.test',
        });
      }
      if (path.endsWith('/logout/')) {
        signedIn = false;
        return http.Response(
          '',
          204,
          headers: {'set-cookie': 'sessionid=""; Max-Age=0; Path=/'},
        );
      }
      if (path == '/api/v1/koleksi/') {
        return json([
          {
            'id': 30,
            'nama_panggilan': 'Pakis jendela',
            'nama_ilmiah': 'Nephrolepis exaltata',
            'jumlah_jurnal': 8,
            'jumlah_log_perawatan': 1,
          },
        ]);
      }
      if (path == '/api/v1/journal/') {
        journalQueries.add(request.url.queryParameters);
      }
      if (path.endsWith('/choices/')) {
        return json({
          'activities': [
            {'value': 'watering', 'label': 'Penyiraman'},
          ],
          'health_statuses': [],
        });
      }
      return json([]);
    });
    final api = AccountApi(
      DjangoSession(baseUrl: 'https://floranity.test', client: client),
    );
    await tester.pumpWidget(MyApp(accountApi: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Floranity'));
    await tester.pumpAndSettle();

    Future<void> tap(String label) async {
      final target = find.text(label).hitTestable();
      final widget = find.text(label);
      if (target.evaluate().isEmpty) await tester.ensureVisible(widget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Akun');
    expect(find.text('Kembali ke ruang tumbuhmu.'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.showKeyboard(fields.at(0));
    expect(tester.testTextInput.isVisible, isTrue);
    await tap('Forum');
    expect(tester.testTextInput.isVisible, isFalse);
    await tap('Akun');
    await tester.enterText(fields.at(0), 'pakis');
    await tester.enterText(fields.at(1), 'Password-123');
    await tap('Masuk');
    expect(find.text('Pencinta pakis'), findsOneWidget);
    expect(find.text('pakis@example.test'), findsOneWidget);

    await tap('Jurnal');
    expect(find.text('Belum ada catatan jurnal.'), findsOneWidget);
    expect(requests, contains('GET /api/v1/journal/'));
    await tap('Koleksi');
    expect(find.text('Masuk sebagai @pakis'), findsOneWidget);
    expect(requests, contains('GET /api/v1/koleksi/'));
    final plant = find.widgetWithText(TanamanCard, 'Pakis jendela');
    await tester.ensureVisible(plant);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(plant) + const Offset(32, 32));
    await tester.pumpAndSettle();
    expect(find.text('1 catatan pertumbuhan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Buka di modul Jurnal'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tap('Buka di modul Jurnal');
    expect(journalQueries.last, {'plant': '30'});
    await tap('Tambah catatan');
    final form = tester.widget<JournalForm>(find.byType(JournalForm));
    expect(form.initialPlant?.id, 30);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tap('Akun');
    await tap('Lihat profil publik');
    expect(find.text('Profil anggota'), findsOneWidget);
    expect(find.text('Pencinta pakis'), findsOneWidget);
    expect(find.text('pakis@example.test'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tap('Keluar akun');
    expect(find.text('Kembali ke ruang tumbuhmu.'), findsOneWidget);
    await tap('Jurnal');
    expect(
      find.text('Masuk untuk melihat dan menambahkan catatan jurnal.'),
      findsOneWidget,
    );
    await tap('Koleksi');
    expect(find.text('Masuk untuk kelola koleksimu'), findsOneWidget);
    expect(
      requests.where((request) => request.endsWith('/login/')),
      hasLength(1),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('registration cannot be dismissed while it is submitted', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final submission = Completer<http.Response>();
    var registerRequests = 0;
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/v1/akun/csrf/':
          return http.Response('{"csrfToken":"test-csrf"}', 200);
        case '/api/v1/akun/register/':
          registerRequests++;
          return submission.future;
        default:
          return http.Response('{"results":[]}', 200);
      }
    });
    final api = AccountApi(
      DjangoSession(baseUrl: 'https://floranity.test', client: client),
    );
    await tester.pumpWidget(MyApp(accountApi: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Floranity'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Akun'));
    await tester.pumpAndSettle();
    final registration = find.text('Belum punya akun? Daftar');
    await tester.ensureVisible(registration);
    await tester.tap(registration);
    await tester.pumpAndSettle();

    final registerScreen = find.byWidgetPredicate(
      (widget) => widget is AuthScreen && widget.register,
    );
    final registrationFields = find.descendant(
      of: registerScreen,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(registrationFields.at(0), 'pakis');
    await tester.enterText(registrationFields.at(1), 'Password-123');
    await tester.enterText(registrationFields.at(2), 'Password-123');

    final submit = find.descendant(
      of: registerScreen,
      matching: find.widgetWithText(FilledButton, 'Daftar'),
    );
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(registerRequests, 1);

    final navigator = Navigator.of(tester.element(registerScreen));
    await navigator.maybePop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(registerScreen, findsOneWidget);

    submission.complete(http.Response('{}', 201));
    await tester.pumpAndSettle();
    expect(find.text('Akun berhasil dibuat. Silakan masuk.'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller
          ?.text,
      'pakis',
    );
    expect(registerScreen, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the current profile photo can be selected for removal', (
    tester,
  ) async {
    final client = MockClient((request) async {
      final payload = request.url.path.endsWith('/csrf/')
          ? {'csrfToken': 'test-csrf'}
          : {
              'user_id': 12,
              'display_name': 'Pencinta pakis',
              'bio': '',
              'avatar_url': 'https://floranity.test/photo.jpg',
              'joined_at': '2026-11-25T19:00:00+07:00',
              'initials': 'P',
            };
      return http.Response(jsonEncode(payload), 200);
    });
    final account = AccountController(
      AccountApi(
        DjangoSession(baseUrl: 'https://floranity.test', client: client),
      ),
    );
    addTearDown(account.dispose);
    await account.login('pakis', 'Password-123');
    await tester.pumpWidget(
      MaterialApp(home: EditProfileScreen(account: account)),
    );
    await tester.pumpAndSettle();

    final remove = find.widgetWithText(CheckboxListTile, 'Hapus foto profil');
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(remove).value, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
