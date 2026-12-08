import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/config/koleksi_config.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';

/// Kartu spesies katalog yang dapat digunakan ulang pada tampilan grid.
class SpesiesCard extends StatelessWidget {
  const SpesiesCard({super.key, required this.spesies, required this.onTap});

  final SpesiesItem spesies;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = KoleksiConfig.resolveMediaUrl(spesies.gambar);

    return Material(
      color: KoleksiColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: KoleksiColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 11,
                child: Hero(
                  tag: 'spesies-${spesies.id}',
                  child: Container(
                    color: KoleksiColors.leafLight,
                    child: imageUrl.startsWith('http')
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const _SpeciesPlaceholder(),
                          )
                        : const _SpeciesPlaceholder(),
                  ),
                ),
              ),
              Expanded(
                flex: 11,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        spesies.namaUmum,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: KoleksiColors.leaf,
                        ),
                      ),
                      if (spesies.namaIlmiah.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          spesies.namaIlmiah,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: KoleksiColors.muted,
                          ),
                        ),
                      ],
                      const Spacer(),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (spesies.penyiraman.isNotEmpty)
                            _CareBadge(
                              icon: Icons.water_drop_outlined,
                              label: spesies.penyiraman,
                            ),
                          if (spesies.cahaya.isNotEmpty)
                            _CareBadge(
                              icon: Icons.wb_sunny_outlined,
                              label: spesies.cahaya,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CareBadge extends StatelessWidget {
  const _CareBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: KoleksiColors.paper,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: KoleksiColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: KoleksiColors.leafAccent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: KoleksiColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeciesPlaceholder extends StatelessWidget {
  const _SpeciesPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(Icons.eco_outlined, size: 38, color: KoleksiColors.leaf),
    );
  }
}
