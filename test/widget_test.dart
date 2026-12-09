import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/akun/akun_page.dart';
import 'package:floranity_mobile/forum/forum_page.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/main.dart';
import 'package:floranity_mobile/schedule/schedule_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Onboarding advances through all 3 slides and enters Beranda on Start your plant Journey',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Floranity'), findsOneWidget);
      expect(find.textContaining('Precise care.'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Start your plant Journey'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your little jungle.'), findsOneWidget);
      expect(find.text('Water today'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pumpAndSettle();
      expect(find.textContaining('Let good'), findsOneWidget);
      expect(find.text('Depok · 31°C'), findsOneWidget);
      expect(find.text('Monty is ready for a drink'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);

      await tester.tap(find.text('Start your plant Journey'));
      await tester.pumpAndSettle();

      expect(find.text('Selamat datang di Floranity'), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(6));
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );

      for (final (tab, page) in [
        ('Jurnal', JournalPage),
        ('Forum', ForumPage),
        ('Jadwal', SchedulePage),
        ('Akun', AkunPage),
        ('Koleksi', KoleksiPage),
      ]) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(find.byType(page), findsOneWidget);
      }
    },
  );

  testWidgets('Journal sign-in selects the existing Akun tab', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start your plant Journey'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jurnal'));
    await tester.pumpAndSettle();
    expect(find.byType(JournalPage), findsOneWidget);
    expect(find.byType(AkunPage), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(AkunPage), findsOneWidget);
    expect(selectedNavigationLabel(tester), 'Akun');
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
    );
  });
  testWidgets('Schedule sign-in selects the existing Akun tab', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start your plant Journey'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk melihat jadwal penyiraman.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(selectedNavigationLabel(tester), 'Akun');
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
    );
  });

  testWidgets(
    'Sign in jumps directly to Akun tab on compact phone without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsOneWidget);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Kembali ke ruang tumbuhmu.'), findsOneWidget);
      for (final label in [
        'Beranda',
        'Koleksi',
        'Jadwal',
        'Jurnal',
        'Forum',
        'Akun',
      ]) {
        final destination = find.widgetWithText(NavigationDestination, label);
        expect(tester.getSize(destination).width, greaterThanOrEqualTo(48));
      }
      expect(selectedNavigationLabel(tester), 'Akun');
      await tester.tap(find.widgetWithText(NavigationDestination, 'Beranda'));
      await tester.pumpAndSettle();
      expect(selectedNavigationLabel(tester), 'Beranda');
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );
    },
  );

  testWidgets(
    'Onboarding supports swipe and renders cleanly on wide Chrome viewport',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Floranity'), findsOneWidget);
      expect(find.textContaining('Precise care.'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your little jungle.'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('Let good'), findsOneWidget);
    },
  );
}

String selectedNavigationLabel(WidgetTester tester) {
  final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
  return (bar.destinations[bar.selectedIndex] as NavigationDestination).label;
}
