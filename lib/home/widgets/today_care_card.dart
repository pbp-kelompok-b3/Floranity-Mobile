import 'package:flutter/material.dart';

import '../../koleksi/theme/koleksi_theme.dart';
import '../../schedule/schedule_api.dart';
import 'home_panel.dart';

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
    return HomePanel(
      tinted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: KoleksiColors.surface,
                foregroundColor: KoleksiColors.leaf,
                child: Icon(Icons.water_drop_outlined, size: 18),
              ),
              SizedBox(width: 10),
              Expanded(child: HomeHeading('Perawatan hari ini')),
            ],
          ),
          const SizedBox(height: 8),
          Text(message),
          for (final entry in pending.take(2))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.water_drop_outlined,
                color: KoleksiColors.leaf,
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
              FilledButton(onPressed: onLog, child: const Text('Catat Log')),
              TextButton(
                onPressed: onSchedule,
                child: const Text('Lihat Jadwal'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
