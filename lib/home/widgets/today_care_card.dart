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
      _ when entries.isEmpty => 'Belum ada jadwal penyiraman hari ini. Buka Jadwal untuk menyinkronkan rekomendasi cuaca.',
      _ when pending.isEmpty => 'Penyiraman terjadwal hari ini sudah selesai.',
      _ => '${pending.length} tanaman memiliki jadwal penyiraman.',
    };
    return HomePanel(
      tinted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HomeHeading('Perawatan hari ini'),
          const SizedBox(height: 8),
          Text(message),
          for (final entry in pending.take(3))
            ListTile(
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
          const Text('Pemupukan dan pemangkasan bisa dicatat di Jurnal.'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(onPressed: onLog, child: const Text('Catat Log')),
              OutlinedButton(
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
