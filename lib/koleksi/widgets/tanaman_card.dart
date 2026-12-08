import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/config/koleksi_config.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';

/// Kartu tanaman koleksi yang dapat digunakan ulang pada tampilan grid.
class TanamanCard extends StatelessWidget {
  const TanamanCard({
    super.key,
    required this.tanaman,
    required this.onTap,
    this.onLongPress,
  });

  final TanamanItem tanaman;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final imageUrl = KoleksiConfig.resolveMediaUrl(tanaman.foto);

    return Material(
      color: KoleksiColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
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
                  tag: 'tanaman-${tanaman.id}',
                  child: Container(
                    color: KoleksiColors.leafLight,
                    child: imageUrl.startsWith('http')
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const _PlantPlaceholder(),
                          )
                        : const _PlantPlaceholder(),
                  ),
                ),
              ),
              Expanded(
                flex: 12,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tanaman.namaPanggilan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: KoleksiColors.leaf,
                        ),
                      ),
                      if (tanaman.namaIlmiah.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          tanaman.namaIlmiah,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: KoleksiColors.muted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      if (tanaman.lokasi.isNotEmpty)
                        Row(
                          children: [
                            const Icon(
                              Icons.place_outlined,
                              size: 13,
                              color: KoleksiColors.muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                tanaman.lokasi,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: KoleksiColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      const Spacer(),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: KoleksiColors.leafLight,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${tanaman.jumlahJurnal} catatan',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: KoleksiColors.leafDark,
                              ),
                            ),
                          ),
                          if (tanaman.tanggalMulai != null &&
                              tanaman.tanggalMulai!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                tanaman.tanggalMulai!,
                                textAlign: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: KoleksiColors.muted,
                                ),
                              ),
                            ),
                          ],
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

class _PlantPlaceholder extends StatelessWidget {
  const _PlantPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.local_florist_outlined,
        size: 38,
        color: KoleksiColors.leaf,
      ),
    );
  }
}
