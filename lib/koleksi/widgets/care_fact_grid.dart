import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';

class CareFactItem {
  const CareFactItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

/// Grid fakta perawatan tanaman (padanan komponen `.fl-fakta` di Floranity web).
class CareFactGrid extends StatelessWidget {
  const CareFactGrid({super.key, required this.facts});

  final List<CareFactItem> facts;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(13.5) / 13.5;
        final widthForText = constraints.maxWidth / scale;
        final columns = widthForText >= 600
            ? 3
            : widthForText >= 300
            ? 2
            : 1;
        const spacing = 10.0;
        final tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final fact in facts)
              SizedBox(
                width: tileWidth,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: KoleksiColors.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: KoleksiColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            fact.icon,
                            size: 16,
                            color: KoleksiColors.leafAccent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              fact.label,
                              style: const TextStyle(
                                fontSize: 12,
                                color: KoleksiColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        fact.value.isEmpty ? 'Tidak ada data' : fact.value,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: KoleksiColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
