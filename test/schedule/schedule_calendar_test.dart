import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:floranity_mobile/schedule/widgets/schedule_calendar.dart';

void main() {
  testWidgets('compact forecast keeps all seven days selectable', (
    tester,
  ) async {
    final today = DateTime(2026, 12, 30);
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 280,
            child: ScheduleCalendar(
              today: today,
              selected: today,
              entries: const [],
              onSelected: (date) => selected = date,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(ChoiceChip), findsNWidgets(7));
    final last = find.byKey(
      ValueKey('schedule-day-${DateTime(2027, 1, 5).toIso8601String()}'),
    );
    expect(tester.getSize(last).height, greaterThanOrEqualTo(48));
    await tester.tap(last);
    expect(selected, DateTime(2027, 1, 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('calendar clamps the displayed month after a date rollover', (
    tester,
  ) async {
    Future<void> show(DateTime today, DateTime selected) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScheduleCalendar(
            today: today,
            selected: selected,
            entries: const [],
            onSelected: (_) {},
          ),
        ),
      ),
    );
    await show(DateTime(2026, 12, 30), DateTime(2027, 1, 1));
    await tester.tap(find.byKey(const ValueKey('schedule-previous-month')));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    // Selected date is unchanged, but the older displayed month is now outside the forecast.
    await show(DateTime(2027, 1, 1), DateTime(2027, 1, 1));
    expect(find.text('January 2027'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('schedule-previous-month')),
          )
          .onPressed,
      isNull,
    );
  });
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
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('schedule-previous-month')),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('schedule-next-month')));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('schedule-next-month')))
          .onPressed,
      isNull,
    );
    final outside = find.byKey(
      ValueKey('schedule-day-${DateTime(2028, 3, 10).toIso8601String()}'),
    );
    expect(tester.widget<InkWell>(outside).onTap, isNull);
    await tester.tap(find.byKey(const ValueKey('schedule-previous-month')));
    await tester.pumpAndSettle();
    expect(leapDay, findsOneWidget);
  });
  testWidgets('selected day has accessible state and forecast dates only', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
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
    } finally {
      // WidgetTester verifies active handles before addTearDown callbacks run.
      semantics.dispose();
    }
  });
}
