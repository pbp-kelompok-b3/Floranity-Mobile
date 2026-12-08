import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/screens/katalog_detail_screen.dart';

void main() {
  testWidgets(
    'KatalogDetailScreen renders species facts, lock notice, and add callback',
    (tester) async {
      var added = false;
      final spesies = sampleSpesiesList.first;

      await tester.pumpWidget(
        MaterialApp(
          home: KatalogDetailScreen(
            spesies: spesies,
            detailTerkunci: true,
            onAddToCollection: () => added = true,
          ),
        ),
      );

      expect(find.text(spesies.namaUmum), findsWidgets);
      expect(find.text(spesies.namaIlmiah), findsOneWidget);
      expect(find.text('Kebutuhan cahaya'), findsOneWidget);
      expect(find.text(spesies.deskripsi), findsOneWidget);
      expect(find.textContaining('paket berbayar'), findsOneWidget);

      await tester.ensureVisible(find.text('Tambah ke koleksi saya'));
      await tester.tap(find.text('Tambah ke koleksi saya'));
      expect(added, isTrue);
    },
  );
}
