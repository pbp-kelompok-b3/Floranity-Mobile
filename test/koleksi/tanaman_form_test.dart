import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';

void main() {
  testWidgets(
    'TanamanFormScreen requires nama_panggilan before advancing step',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: TanamanFormScreen()));

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Nama panggilan tidak boleh kosong.'), findsOneWidget);
      expect(find.text('Lanjut'), findsOneWidget);
    },
  );

  testWidgets(
    'TanamanFormScreen pre-fills from species and submits draft on last step',
    (tester) async {
      Tanaman? result;
      final species = sampleSpesiesList.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<Tanaman>(
                    MaterialPageRoute(
                      builder: (_) =>
                          TanamanFormScreen(initialSpesies: species),
                    ),
                  );
                },
                child: const Text('Buka form'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka form'));
      await tester.pumpAndSettle();

      expect(find.text(species.namaUmum), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Lokasi'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Pratinjau Kartu'), findsOneWidget);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.namaPanggilan, species.namaUmum);
      expect(result!.spesiesId, species.id);
    },
  );
}
