import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_tab.dart';
import 'package:floranity_mobile/koleksi/widgets/tanaman_card.dart';

void main() {
  testWidgets('KoleksiTab filters by search query and resets filter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: KoleksiTab(onSelectTanaman: (_) {})),
      ),
    );

    expect(find.text('Basil dapur'), findsOneWidget);
    expect(find.text('Monstera meja belajar'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Basil');
    await tester.pumpAndSettle();

    expect(find.text('Basil dapur'), findsOneWidget);
    expect(find.text('Monstera meja belajar'), findsNothing);

    await tester.ensureVisible(find.text('Hapus filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus filter'));
    await tester.pumpAndSettle();

    expect(find.text('Basil dapur'), findsOneWidget);
    expect(find.text('Monstera meja belajar'), findsOneWidget);
  });

  testWidgets('KoleksiTab sorts plants alphabetically with Nama A–Z chip', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: KoleksiTab(onSelectTanaman: (_) {})),
      ),
    );

    await tester.tap(find.text('Nama A–Z'));
    await tester.pumpAndSettle();

    final firstCard = tester.widget<TanamanCard>(
      find.byType(TanamanCard).first,
    );
    expect(firstCard.tanaman.namaPanggilan, 'Basil dapur');
  });
}
