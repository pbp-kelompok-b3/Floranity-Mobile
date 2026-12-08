import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/widgets/spesies_card.dart';
import 'package:floranity_mobile/koleksi/widgets/tanaman_card.dart';

void main() {
  testWidgets('TanamanCard displays plant info and handles tap', (
    tester,
  ) async {
    var tapped = false;
    final tanaman = sampleTanamanList.first;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 200,
              height: 256,
              child: TanamanCard(tanaman: tanaman, onTap: () => tapped = true),
            ),
          ),
        ),
      ),
    );

    expect(find.text(tanaman.namaPanggilan), findsOneWidget);
    expect(find.text(tanaman.namaIlmiah), findsOneWidget);
    expect(find.text(tanaman.lokasi), findsOneWidget);
    expect(find.text('${tanaman.jumlahJurnal} catatan'), findsOneWidget);

    await tester.tap(find.byType(TanamanCard));
    expect(tapped, isTrue);
  });

  testWidgets('SpesiesCard displays species care badges and handles tap', (
    tester,
  ) async {
    var tapped = false;
    final spesies = sampleSpesiesList.first;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 200,
              height: 252,
              child: SpesiesCard(spesies: spesies, onTap: () => tapped = true),
            ),
          ),
        ),
      ),
    );

    expect(find.text(spesies.namaUmum), findsOneWidget);
    expect(find.text(spesies.namaIlmiah), findsOneWidget);
    expect(find.text(spesies.penyiraman), findsOneWidget);
    expect(find.text(spesies.cahaya), findsOneWidget);

    await tester.tap(find.byType(SpesiesCard));
    expect(tapped, isTrue);
  });
}
