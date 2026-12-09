import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_form_screen.dart';

import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';

import 'koleksi_test_fixtures.dart';

void main() {
  testWidgets('failed save keeps the draft and allows retry', (tester) async {
    final firstAttempt = Completer<Tanaman>();
    Tanaman? result;
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<Tanaman>(
                  MaterialPageRoute(
                    builder: (_) => TanamanFormScreen(
                      initialSpesies: sampleSpesiesList.first,
                      onSave: (draft) async {
                        if (++attempts == 1) return firstAttempt.future;
                        return draft.copyWith(id: 7);
                      },
                    ),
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
    await tester.enterText(find.byType(TextFormField).first, 'Pakis dapur');
    for (var step = 0; step < 2; step++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await Navigator.of(tester.element(find.byType(TanamanFormScreen)))
        .maybePop();
    expect(find.byType(TanamanFormScreen), findsOneWidget);
    firstAttempt.completeError(
      const KoleksiApiException('Server sedang sibuk.'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Server sedang sibuk.'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Buang perubahan?'), findsOneWidget);
    await tester.tap(find.text('Lanjut mengedit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(result?.namaPanggilan, 'Pakis dapur');
    expect(result?.id, 7);
  });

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
