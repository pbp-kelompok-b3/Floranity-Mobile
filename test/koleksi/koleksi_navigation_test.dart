import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/koleksi/screens/katalog_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_detail_screen.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';

void main() {
  testWidgets('KoleksiPage navigates to TanamanDetailScreen on card tap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: KoleksiPage(usePreviewData: true)),
    );

    await tester.ensureVisible(find.text('Monstera meja belajar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monstera meja belajar'));
    await tester.pumpAndSettle();

    expect(find.byType(TanamanDetailScreen), findsOneWidget);
    expect(find.text('Buka di modul Jurnal'), findsOneWidget);
  });

  testWidgets(
    'KoleksiPage navigates from Katalog to KatalogDetailScreen and pre-filled form',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: KoleksiPage(usePreviewData: true)),
      );

      await tester.tap(find.text('Katalog Spesies'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Monstera'));
      await tester.pumpAndSettle();

      expect(find.byType(KatalogDetailScreen), findsOneWidget);

      await tester.ensureVisible(find.text('Tambah ke koleksi saya'));
      await tester.tap(find.text('Tambah ke koleksi saya'));
      await tester.pumpAndSettle();

      expect(find.byType(TanamanFormScreen), findsOneWidget);
      expect(find.text('Monstera'), findsOneWidget);
    },
  );
}
