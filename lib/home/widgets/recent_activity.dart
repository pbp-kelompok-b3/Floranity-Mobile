import 'package:flutter/material.dart';

import '../../journal/models/journal_data.dart';
import '../../koleksi/theme/koleksi_theme.dart';
import 'home_panel.dart';

class RecentActivity extends StatelessWidget {
  const RecentActivity({
    super.key,
    required this.snapshot,
    required this.onViewAll,
  });

  final AsyncSnapshot<List<JournalEntry>> snapshot;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final entries = snapshot.data ?? const <JournalEntry>[];
    final message = switch (snapshot) {
      AsyncSnapshot(connectionState: ConnectionState.waiting) =>
        'Memuat catatan…',
      AsyncSnapshot(hasError: true) => 'Catatan gagal dimuat.',
      _ when entries.isEmpty => 'Belum ada catatan perawatan.',
      _ => null,
    };
    return HomePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HomeHeading('Aktivitas terbaru'),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(message),
            )
          else
            for (final entry in entries.take(3))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.eco_outlined,
                  color: KoleksiColors.leaf,
                ),
                title: Text(entry.plantName),
                subtitle: Text(
                  '${entry.activityLabel} · ${MaterialLocalizations.of(context).formatCompactDate(entry.occurredAt)}',
                ),
              ),
          TextButton(
            onPressed: onViewAll,
            child: const Text('Lihat semua catatan'),
          ),
        ],
      ),
    );
  }
}
