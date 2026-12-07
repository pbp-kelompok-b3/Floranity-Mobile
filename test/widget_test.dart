import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/main.dart';

void main() {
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

      expect(find.text('Halaman Koleksi & Katalog Tanaman'), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );

      for (final (tab, page) in [
        ('Jurnal', 'Halaman Jadwal & Log Perawatan'),
        ('Forum', 'Halaman Forum & Observasi Komunitas'),
        ('Akun', 'Halaman Autentikasi & Profil'),
        ('Koleksi', 'Halaman Koleksi & Katalog Tanaman'),
      ]) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(find.text(page), findsOneWidget);
      }
    },
  );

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

      expect(find.text('Halaman Autentikasi & Profil'), findsOneWidget);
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
