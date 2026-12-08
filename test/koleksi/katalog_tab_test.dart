import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/koleksi_page.dart';
import 'package:floranity_mobile/koleksi/widgets/katalog_tab.dart';

void main() {
  testWidgets('KatalogTab searches species and shows empty state on no match', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: KatalogTab(onSelectSpesies: (_) {})),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Tomat');
    await tester.pumpAndSettle();
    expect(find.text('Solanum lycopersicum'), findsOneWidget);
    expect(find.text('Monstera deliciosa'), findsNothing);

    await tester.enterText(find.byType(TextField), 'TidakAda');
    await tester.pumpAndSettle();
    expect(find.text('Hapus filter'), findsWidgets);
  });

  testWidgets('KoleksiPage switches between Koleksi Saya and Katalog Spesies', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: KoleksiPage(usePreviewData: true)),
    );

    expect(find.text('Tambah tanaman'), findsOneWidget);

    await tester.tap(find.text('Katalog Spesies'));
    await tester.pumpAndSettle();

    expect(find.text('Cari spesies (misal: monstera, basil)'), findsOneWidget);
    expect(find.text('Tambah tanaman'), findsNothing);
  });
}
