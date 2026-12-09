import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/schedule/widgets/schedule_calendar.dart';

void main() {
  testWidgets('calendar handles leap day and month boundaries', (tester) async {
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScheduleCalendar(
            today: DateTime(2028, 2, 28),
            selected: DateTime(2028, 2, 28),
            entries: const [],
            onSelected: (date) => selected = date,
          ),
        ),
      ),
    );
    final leapDay = find.byKey(
      ValueKey('schedule-day-${DateTime(2028, 2, 29).toIso8601String()}'),
    );
    await tester.tap(leapDay);
    expect(selected, DateTime(2028, 2, 29));
    expect(
      tester.widget<IconButton>(find.byTooltip('Bulan sebelumnya')).onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(
      tester.widget<IconButton>(find.byTooltip('Bulan berikutnya')).onPressed,
      isNull,
    );
    final outside = find.byKey(
      ValueKey('schedule-day-${DateTime(2028, 3, 10).toIso8601String()}'),
    );
    expect(tester.widget<InkWell>(outside).onTap, isNull);
    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await tester.pumpAndSettle();
    expect(leapDay, findsOneWidget);
  });
  testWidgets('selected day has accessible state and forecast dates only', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScheduleCalendar(
            today: DateTime(2026, 12, 9),
            selected: DateTime(2026, 12, 9),
            entries: const [],
            onSelected: (_) {},
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('.*0 jadwal')), findsWidgets);
    final yesterday = find.byKey(
      ValueKey('schedule-day-${DateTime(2026, 12, 8).toIso8601String()}'),
    );
    expect(tester.widget<InkWell>(yesterday).onTap, isNull);
    final last = find.byKey(
      ValueKey('schedule-day-${DateTime(2026, 12, 15).toIso8601String()}'),
    );
    expect(tester.widget<InkWell>(last).onTap, isNotNull);
  });
}
