import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/akun/akun_page.dart';
import 'package:floranity_mobile/forum/forum_page.dart';
import 'package:floranity_mobile/journal/widgets/journal_page.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Onboarding advances through all 3 slides and enters four-tab app on Start your plant Journey',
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

      expect(find.byType(KoleksiPage), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );

      for (final (tab, page) in [
        ('Jurnal', JournalPage),
        ('Forum', ForumPage),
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
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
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
