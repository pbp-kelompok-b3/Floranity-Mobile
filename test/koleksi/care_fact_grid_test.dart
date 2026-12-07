import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/koleksi/widgets/care_fact_grid.dart';

void main() {
  testWidgets(
    'CareFactGrid renders labels, values, and fallback for empty values',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: CareFactGrid(
                facts: [
                  CareFactItem(
                    icon: Icons.wb_sunny_outlined,
                    label: 'Kebutuhan cahaya',
                    value: 'Matahari Penuh',
                  ),
                  CareFactItem(
                    icon: Icons.water_drop_outlined,
                    label: 'Kebutuhan air',
                    value: '',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Kebutuhan cahaya'), findsOneWidget);
      expect(find.text('Matahari Penuh'), findsOneWidget);
      expect(find.text('Kebutuhan air'), findsOneWidget);
      expect(find.text('Tidak ada data'), findsOneWidget);
    },
  );
}
