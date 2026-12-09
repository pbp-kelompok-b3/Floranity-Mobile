import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';
import '../../schedule/schedule_api.dart';
import '../theme/home_theme.dart';

class TodayCareCard extends StatelessWidget {
  const TodayCareCard({
    super.key,
    required this.snapshot,
    required this.onLog,
    required this.onSchedule,
  });

  final AsyncSnapshot<List<ScheduleEntry>> snapshot;
  final VoidCallback onLog, onSchedule;

  @override
  Widget build(BuildContext context) {
    final entries = snapshot.data ?? const <ScheduleEntry>[];
    final pending = entries.where(
      (entry) => entry.status == ScheduleStatus.planned,
    );
    final message = switch (snapshot) {
      AsyncSnapshot(hasError: true) => 'Jadwal gagal dimuat.',
      AsyncSnapshot(connectionState: ConnectionState.waiting) =>
        'Memuat jadwal hari ini…',
      _ when entries.isEmpty => 'Belum ada jadwal penyiraman hari ini.',
      _ when pending.isEmpty => 'Penyiraman hari ini selesai.',
      _ => '${pending.length} tanaman memiliki jadwal penyiraman.',
    };
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: HomeTheme.featuredDecoration,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: HomeTheme.sage,
                foregroundColor: KoleksiColors.leaf,
                child: Icon(Icons.water_drop_outlined, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Perawatan hari ini',
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: const TextStyle(color: HomeTheme.onFeatured),
            ),
          ),
          for (final entry in pending.take(2))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.water_drop_outlined,
                color: HomeTheme.onFeatured,
              ),
              titleTextStyle: textTheme.titleSmall?.copyWith(
                color: Colors.white,
              ),
              subtitleTextStyle: textTheme.bodySmall?.copyWith(
                color: HomeTheme.onFeatured,
              ),
              title: Text(entry.plantName),
              subtitle: entry.recommendation.isEmpty
                  ? null
                  : Text(entry.recommendation),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: onLog,
                style: FilledButton.styleFrom(
                  backgroundColor: HomeTheme.sage,
                  foregroundColor: KoleksiColors.leafDark,
                ),
                child: const Text('Catat perawatan'),
              ),
              TextButton(
                onPressed: onSchedule,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Lihat Jadwal'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
