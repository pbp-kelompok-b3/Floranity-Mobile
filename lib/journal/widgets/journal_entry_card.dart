import 'package:flutter/material.dart';

import '../models/journal_data.dart';
import '../theme/journal_style.dart';

class JournalEntryCard extends StatelessWidget {
  const JournalEntryCard({
    super.key,
    required this.entry,
    required this.photoUri,
    required this.confirmingDelete,
    this.onEdit,
    this.onDeleteRequested,
    this.onCancelDelete,
    this.onConfirmDelete,
  });

  final JournalEntry entry;
  final Uri Function(String) photoUri;
  final bool confirmingDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onDeleteRequested;
  final VoidCallback? onCancelDelete;
  final VoidCallback? onConfirmDelete;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatMediumDate(entry.occurredAt);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(entry.occurredAt),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final photo = entry.photo;
    final details = <String>[
      entry.plantSpecies,
      entry.plantType,
      entry.healthTags,
      entry.notes,
      if (entry.waterVolume.isNotEmpty) '${entry.waterVolume} mL',
      if (entry.fertilizer.isNotEmpty) 'Pupuk: ${entry.fertilizer}',
      if (entry.temperature case final value?) '$value °C',
      if (entry.humidity case final value?) 'Kelembapan $value%',
      if (entry.rainfall case final value?) 'Hujan $value mm',
    ].where((detail) => detail.isNotEmpty).toList();
    const placeholder = ColoredBox(
      color: JournalStyle.soft,
      child: Center(child: Icon(Icons.eco_outlined, color: JournalStyle.leaf)),
    );
    return Container(
      decoration: JournalStyle.panel(),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox.square(
              dimension: 64,
              child: photo == null || photo.isEmpty
                  ? placeholder
                  : Image.network(
                      photoUri(photo).toString(),
                      fit: BoxFit.cover,
                      semanticLabel: "Foto ${entry.plantName}",
                      errorBuilder: (_, _, _) => placeholder,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.plantName,
                  style: const TextStyle(
                    color: JournalStyle.leaf,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "$date, $time · ${entry.activityLabel}",
                  style: const TextStyle(
                    color: JournalStyle.muted,
                    fontSize: 13,
                  ),
                ),
                if (entry.health != 'unknown')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: JournalStyle.soft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        child: Text(
                          entry.healthLabel,
                          style: const TextStyle(color: JournalStyle.leaf),
                        ),
                      ),
                    ),
                  ),
                if (details.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(details.join('\n')),
                  ),
                if (confirmingDelete) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: const Text('Hapus permanen catatan ini?'),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: onCancelDelete,
                        child: const Text('Urungkan'),
                      ),
                      OutlinedButton(
                        onPressed: onConfirmDelete,
                        child: const Text('Hapus permanen'),
                      ),
                    ],
                  ),
                ] else
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: onEdit,
                        child: const Text('Ubah'),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Opsi catatan',
                        enabled: onDeleteRequested != null,
                        onSelected: (_) => onDeleteRequested?.call(),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'delete', child: Text('Hapus')),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
