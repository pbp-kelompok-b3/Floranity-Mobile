import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/tanaman_card.dart';

enum KoleksiSort { terbaru, nama, lama }

/// Tab "Koleksi Saya" yang menampilkan ringkasan, pencarian, pengurutan, dan grid tanaman.
class KoleksiTab extends StatefulWidget {
  const KoleksiTab({
    super.key,
    this.items,
    required this.onSelectTanaman,
    this.onLongPressTanaman,
    this.onExploreCatalog,
  });

  final List<TanamanItem>? items;
  final ValueChanged<TanamanItem> onSelectTanaman;
  final ValueChanged<TanamanItem>? onLongPressTanaman;
  final VoidCallback? onExploreCatalog;

  @override
  State<KoleksiTab> createState() => _KoleksiTabState();
}

class _KoleksiTabState extends State<KoleksiTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  KoleksiSort _sort = KoleksiSort.terbaru;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TanamanItem> get _sourceItems => widget.items ?? sampleTanamanList;

  List<TanamanItem> get _filteredItems {
    final q = _query.trim().toLowerCase();
    final items = _sourceItems.where((item) {
      if (q.isEmpty) return true;
      return item.namaPanggilan.toLowerCase().contains(q) ||
          item.namaIlmiah.toLowerCase().contains(q) ||
          item.lokasi.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case KoleksiSort.nama:
        items.sort(
          (a, b) => a.namaPanggilan.toLowerCase().compareTo(
            b.namaPanggilan.toLowerCase(),
          ),
        );
      case KoleksiSort.lama:
        items.sort(
          (a, b) => (a.tanggalMulai ?? '').compareTo(b.tanggalMulai ?? ''),
        );
      case KoleksiSort.terbaru:
        items.sort((a, b) => b.id.compareTo(a.id));
    }
    return items;
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _sort = KoleksiSort.terbaru;
    });
  }

  int _columnCountForWidth(double width) {
    if (width < 360) return 1;
    if (width < 640) return 2;
    if (width < 980) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;
    final totalCatatan = _sourceItems.fold<int>(
      0,
      (sum, item) => sum + item.jumlahJurnal,
    );
    final hasActiveFilter = _query.isNotEmpty || _sort != KoleksiSort.terbaru;

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth > 1080
            ? 1080.0
            : constraints.maxWidth;
        final columns = _columnCountForWidth(contentWidth - 32);

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: contentWidth,
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _SummaryInfoCard(
                                icon: Icons.yard_outlined,
                                title: 'Total Koleksi',
                                value: '${_sourceItems.length} tanaman',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _SummaryInfoCard(
                                icon: Icons.menu_book_outlined,
                                title: 'Catatan Tumbuh',
                                value: '$totalCatatan entri',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          decoration: InputDecoration(
                            hintText:
                                'Cari nama panggilan, spesies, atau lokasi',
                            prefixIcon: const Icon(
                              Icons.search,
                              color: KoleksiColors.leafAccent,
                            ),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                    icon: const Icon(Icons.close, size: 18),
                                    tooltip: 'Hapus pencarian',
                                  )
                                : null,
                            filled: true,
                            fillColor: KoleksiColors.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: KoleksiColors.border,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: KoleksiColors.border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: KoleksiColors.leaf,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _SortChip(
                                label: 'Terbaru',
                                selected: _sort == KoleksiSort.terbaru,
                                onSelected: () =>
                                    setState(() => _sort = KoleksiSort.terbaru),
                              ),
                              const SizedBox(width: 8),
                              _SortChip(
                                label: 'Nama A–Z',
                                selected: _sort == KoleksiSort.nama,
                                onSelected: () =>
                                    setState(() => _sort = KoleksiSort.nama),
                              ),
                              const SizedBox(width: 8),
                              _SortChip(
                                label: 'Terlama',
                                selected: _sort == KoleksiSort.lama,
                                onSelected: () =>
                                    setState(() => _sort = KoleksiSort.lama),
                              ),
                              if (hasActiveFilter) ...[
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: _resetFilters,
                                  icon: const Icon(
                                    Icons.filter_alt_off_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Hapus filter'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: KoleksiColors.leaf,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Menampilkan ${items.length} tanaman'
                          '${_query.trim().isNotEmpty ? ' untuk “${_query.trim()}”' : ''}.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: KoleksiColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (items.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: KoleksiColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: KoleksiColors.border),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off_outlined,
                              size: 40,
                              color: KoleksiColors.muted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _query.trim().isNotEmpty
                                  ? 'Tidak ada tanaman yang cocok dengan "${_query.trim()}".'
                                  : 'Belum ada tanaman di koleksimu.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: KoleksiColors.muted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (hasActiveFilter)
                              OutlinedButton(
                                onPressed: _resetFilters,
                                child: const Text('Tampilkan semua koleksi'),
                              )
                            else if (widget.onExploreCatalog != null)
                              FilledButton(
                                onPressed: widget.onExploreCatalog,
                                style: FilledButton.styleFrom(
                                  backgroundColor: KoleksiColors.leaf,
                                ),
                                child: const Text('Cari spesies di katalog'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 256,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final tanaman = items[index];
                        return TanamanCard(
                          tanaman: tanaman,
                          onTap: () => widget.onSelectTanaman(tanaman),
                          onLongPress: widget.onLongPressTanaman == null
                              ? null
                              : () => widget.onLongPressTanaman!(tanaman),
                        );
                      }, childCount: items.length),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryInfoCard extends StatelessWidget {
  const _SummaryInfoCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: KoleksiColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KoleksiColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: KoleksiColors.leafLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: KoleksiColors.leaf),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: KoleksiColors.muted,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: KoleksiColors.leaf,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: KoleksiColors.leaf,
      backgroundColor: KoleksiColors.surface,
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : KoleksiColors.ink,
      ),
      side: BorderSide(
        color: selected ? KoleksiColors.leaf : KoleksiColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      showCheckmark: false,
    );
  }
}
