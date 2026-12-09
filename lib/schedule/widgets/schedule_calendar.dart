import 'package:flutter/material.dart';

import '../../journal/theme/journal_style.dart';
import '../schedule_api.dart';

DateTime scheduleDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);

/// A month overview; only dates covered by the server's seven-day forecast
/// are selectable, so missing history is never represented as an empty agenda.
class ScheduleCalendar extends StatefulWidget {
  const ScheduleCalendar({
    super.key,
    required this.today,
    required this.selected,
    required this.entries,
    required this.onSelected,
    this.enabled = true,
  });
  final DateTime today, selected;
  final List<ScheduleEntry> entries;
  final ValueChanged<DateTime> onSelected;
  final bool enabled;
  @override
  State<ScheduleCalendar> createState() => _ScheduleCalendarState();
}

class _ScheduleCalendarState extends State<ScheduleCalendar> {
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);
  @override
  void didUpdateWidget(covariant ScheduleCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateUtils.isSameDay(oldWidget.selected, widget.selected)) {
      _month = DateTime(widget.selected.year, widget.selected.month);
    }
    final start = DateTime(widget.today.year, widget.today.month);
    final lastDay = DateTime(
      widget.today.year,
      widget.today.month,
      widget.today.day + 6,
    );
    final end = DateTime(lastDay.year, lastDay.month);
    if (_month.isBefore(start)) _month = start;
    if (_month.isAfter(end)) _month = end;
  }

  void _move(int offset) =>
      setState(() => _month = DateTime(_month.year, _month.month + offset));
  @override
  Widget build(BuildContext context) {
    final today = scheduleDay(widget.today);
    final end = DateTime(today.year, today.month, today.day + 6);
    final firstMonth = DateTime(today.year, today.month);
    final lastMonth = DateTime(end.year, end.month);
    final offset = (_month.weekday - DateTime.monday) % 7;
    final length = DateUtils.getDaysInMonth(_month.year, _month.month);
    final cells = ((offset + length) / 7).ceil() * 7;
    final counts = <DateTime, int>{};
    for (final entry in widget.entries) {
      final date = scheduleDay(entry.date);
      counts.update(date, (count) => count + 1, ifAbsent: () => 1);
    }
    final localizations = MaterialLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledDay = MediaQuery.textScalerOf(context).scale(14);
        if (constraints.maxWidth < 384 || scaledDay > 19) {
          return _forecastDates(context, today, counts);
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    localizations.formatMonthYear(_month),
                    style: const TextStyle(
                      color: JournalStyle.leaf,
                      fontWeight: FontWeight.w600,
                      fontSize: 20,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('schedule-previous-month'),
                  tooltip: 'Bulan sebelumnya',
                  onPressed: widget.enabled && _month.isAfter(firstMonth)
                      ? () => _move(-1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  key: const ValueKey('schedule-next-month'),
                  tooltip: 'Bulan berikutnya',
                  onPressed: widget.enabled && _month.isBefore(lastMonth)
                      ? () => _move(1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final day in [
                  'Sen',
                  'Sel',
                  'Rab',
                  'Kam',
                  'Jum',
                  'Sab',
                  'Min',
                ])
                  Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: TextStyle(
                          fontSize: 11,
                          color: JournalStyle.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              primary: false,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cells,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent:
                    32 + MediaQuery.textScalerOf(context).scale(14) * 1.3,
              ),
              itemBuilder: (context, index) {
                final day = index - offset + 1;
                if (day < 1 || day > length) return const SizedBox.shrink();
                final date = DateTime(_month.year, _month.month, day);
                final covered = !date.isBefore(today) && !date.isAfter(end);
                final selected = DateUtils.isSameDay(date, widget.selected);
                final isToday = DateUtils.isSameDay(date, today);
                final count = counts[date] ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Semantics(
                    label:
                        '${localizations.formatFullDate(date)}, ${covered ? '$count jadwal' : 'di luar prakiraan'}',
                    selected: selected,
                    button: true,
                    enabled: covered && widget.enabled,
                    child: InkWell(
                      key: ValueKey('schedule-day-${date.toIso8601String()}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: covered && widget.enabled
                          ? () => widget.onSelected(date)
                          : null,
                      child: Ink(
                        decoration: BoxDecoration(
                          color: selected ? JournalStyle.leaf : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !selected
                              ? Border.all(color: JournalStyle.olive)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ExcludeSemantics(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$day',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: selected || isToday
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: selected
                                        ? Colors.white
                                        : covered
                                        ? JournalStyle.leaf
                                        : JournalStyle.line,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: count > 0
                                    ? selected
                                          ? Colors.white
                                          : JournalStyle.olive
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Prakiraan tersedia untuk 7 hari ke depan. Titik menandai jadwal.',
              style: TextStyle(fontSize: 12, color: JournalStyle.muted),
            ),
          ],
        );
      },
    );
  }

  Widget _forecastDates(
    BuildContext context,
    DateTime today,
    Map<DateTime, int> counts,
  ) {
    final dates = List.generate(7, (offset) {
      return DateTime(today.year, today.month, today.day + offset);
    });
    final localizations = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilih tanggal',
          style: TextStyle(
            color: JournalStyle.leaf,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final date in dates)
              Semantics(
                label:
                    '${localizations.formatFullDate(date)}, '
                    '${counts[date] ?? 0} jadwal',
                child: ChoiceChip(
                  key: ValueKey('schedule-day-${date.toIso8601String()}'),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.standard,
                  showCheckmark: false,
                  avatar: (counts[date] ?? 0) > 0
                      ? const Icon(Icons.circle, size: 8)
                      : null,
                  label: ExcludeSemantics(
                    child: Text(localizations.formatShortMonthDay(date)),
                  ),
                  selected: DateUtils.isSameDay(date, widget.selected),
                  onSelected: widget.enabled
                      ? (_) => widget.onSelected(date)
                      : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Titik menandai tanggal yang memiliki jadwal.',
          style: TextStyle(fontSize: 12, color: JournalStyle.muted),
        ),
      ],
    );
  }
}
