import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/screens/tanaman_detail_screen.dart';

void main() {
  testWidgets(
    'TanamanDetailScreen shows plant facts and journal handoff link',
    (tester) async {
      var openedJournal = false;
      final tanaman = sampleTanamanList.first;

      await tester.pumpWidget(
        MaterialApp(
          home: TanamanDetailScreen(
            tanaman: tanaman,
            onOpenJournal: (selected) async {
              expect(selected.id, tanaman.id);
              openedJournal = true;
              return selected;
            },
          ),
        ),
      );

      expect(find.text(tanaman.namaPanggilan), findsWidgets);
      expect(find.text(tanaman.lokasi), findsOneWidget);
      expect(find.text('Jurnal pertumbuhan'), findsOneWidget);
      expect(
        find.text('${tanaman.jumlahJurnal} catatan pertumbuhan'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Buka di modul Jurnal'));
      await tester.tap(find.text('Buka di modul Jurnal'));
      await tester.pumpAndSettle();

      expect(openedJournal, isTrue);
    },
  );

  testWidgets(
    'TanamanDetailScreen shows delete confirmation dialog and invokes onDelete',
    (tester) async {
      var deletedCalled = false;
      final tanaman = sampleTanamanList.first;

      await tester.pumpWidget(
        MaterialApp(
          home: TanamanDetailScreen(
            tanaman: tanaman,
            onDelete: (_) async {
              deletedCalled = true;
              return true;
            },
          ),
        ),
      );

      await tester.ensureVisible(find.text('Hapus tanaman'));
      await tester.tap(find.text('Hapus tanaman'));
      await tester.pumpAndSettle();

      expect(find.text('Ya, hapus'), findsOneWidget);
      await tester.tap(find.text('Ya, hapus'));
      await tester.pumpAndSettle();

      expect(deletedCalled, isTrue);
    },
  );
}
