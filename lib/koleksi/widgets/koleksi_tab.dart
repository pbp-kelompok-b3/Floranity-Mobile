import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:floranity_mobile/koleksi/config/koleksi_config.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/tanaman_card.dart';

enum KoleksiSort { terbaru, nama, lama }

/// Tab "Koleksi Saya" yang menampilkan ringkasan, pencarian, pengurutan, dan
/// grid tanaman (mendukung API via [KoleksiProvider] maupun preview lokal).
class KoleksiTab extends StatefulWidget {
  const KoleksiTab({
    super.key,
    this.items,
    required this.onSelectTanaman,
    this.onLongPressTanaman,
    this.onExploreCatalog,
    this.provider,
    this.headerBanner,
  });

  final List<TanamanItem>? items;
  final ValueChanged<TanamanItem> onSelectTanaman;
  final ValueChanged<TanamanItem>? onLongPressTanaman;
  final VoidCallback? onExploreCatalog;
  final KoleksiProvider? provider;
  final Widget? headerBanner;

  @override
  State<KoleksiTab> createState() => _KoleksiTabState();
}

class _KoleksiTabState extends State<KoleksiTab> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;
  String _query = '';
  KoleksiSort _sort = KoleksiSort.terbaru;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  KoleksiProvider? _resolveProvider({required bool listen}) {
    if (widget.provider != null) {
      return widget.provider;
    }
    if (widget.items != null) {
      return null;
    }
    try {
      return listen
          ? context.watch<KoleksiProvider>()
          : context.read<KoleksiProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  String _sortCode(KoleksiSort sort) {
    switch (sort) {
      case KoleksiSort.nama:
        return 'nama';
      case KoleksiSort.lama:
        return 'lama';
      case KoleksiSort.terbaru:
        return 'terbaru';
    }
  }

  List<TanamanItem> get _localItems {
    final source = widget.items ?? sampleTanamanList;
    final q = _query.trim().toLowerCase();
    final items = source.where((item) {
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

  void _onSearchChanged(String value, KoleksiProvider? provider) {
    setState(() => _query = value);
    if (provider == null) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(KoleksiConfig.searchDebounce, () {
      if (mounted) {
        provider.loadKoleksi(query: _query, urut: _sortCode(_sort));
      }
    });
  }

  void _clearSearch(KoleksiProvider? provider) {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() => _query = '');
    provider?.loadKoleksi(query: '', urut: _sortCode(_sort));
  }

  void _onSortSelected(KoleksiSort nextSort, KoleksiProvider? provider) {
    _debounceTimer?.cancel();
    setState(() => _sort = nextSort);
    provider?.loadKoleksi(query: _query, urut: _sortCode(nextSort));
  }

  void _resetFilters(KoleksiProvider? provider) {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _query = '';
      _sort = KoleksiSort.terbaru;
    });
    provider?.loadKoleksi(query: '', urut: 'terbaru');
  }

  int _columnCountForWidth(double width) {
    if (width < 360) return 1;
    if (width < 640) return 2;
    if (width < 980) return 3;
    return 4;
  }

  Widget _buildContent(BuildContext context, KoleksiProvider? provider) {
    final isApiMode = provider != null;
    final items = isApiMode
        ? provider.koleksi.map((item) => item.toPreviewItem()).toList()
        : _localItems;
    final totalBasis = isApiMode ? items : (widget.items ?? sampleTanamanList);
    final totalCatatan = totalBasis.fold<int>(
      0,
      (sum, item) => sum + item.jumlahJurnal,
    );
    final isLoading =
        isApiMode && provider.koleksiStatus == KoleksiLoadStatus.loading;
    final isError =
        isApiMode && provider.koleksiStatus == KoleksiLoadStatus.error;
    final hasActiveFilter = _query.isNotEmpty || _sort != KoleksiSort.terbaru;

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth > 1080
            ? 1080.0
            : constraints.maxWidth;
        final columns = _columnCountForWidth(contentWidth - 32);

        final scrollView = CustomScrollView(
          physics: isApiMode ? const AlwaysScrollableScrollPhysics() : null,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.headerBanner != null) ...[
                      widget.headerBanner!,
                      const SizedBox(height: 10),
                    ],
                    if (isApiMode && provider.koleksiFromCache) ...[
                      const _OfflineBanner(
                        text: 'Menampilkan data koleksi tersimpan (offline).',
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryInfoCard(
                            icon: Icons.yard_outlined,
                            title: 'Total Koleksi',
                            value: '${totalBasis.length} tanaman',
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
                      onChanged: (value) => _onSearchChanged(value, provider),
                      decoration: InputDecoration(
                        hintText: 'Cari nama panggilan, spesies, atau lokasi',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: KoleksiColors.leafAccent,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                onPressed: () => _clearSearch(provider),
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
                                _onSortSelected(KoleksiSort.terbaru, provider),
                          ),
                          const SizedBox(width: 8),
                          _SortChip(
                            label: 'Nama A–Z',
                            selected: _sort == KoleksiSort.nama,
                            onSelected: () =>
                                _onSortSelected(KoleksiSort.nama, provider),
                          ),
                          const SizedBox(width: 8),
                          _SortChip(
                            label: 'Terlama',
                            selected: _sort == KoleksiSort.lama,
                            onSelected: () =>
                                _onSortSelected(KoleksiSort.lama, provider),
                          ),
                          if (hasActiveFilter) ...[
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: () => _resetFilters(provider),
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
                    if (isLoading && items.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const ClipRRect(
                        borderRadius: BorderRadius.all(Radius.circular(4)),
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          color: KoleksiColors.leaf,
                          backgroundColor: KoleksiColors.leafLight,
                        ),
                      ),
                    ],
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
            if (isLoading && items.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 28, 16, 88),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: CircularProgressIndicator(color: KoleksiColors.leaf),
                  ),
                ),
              )
            else if (isError && items.isEmpty)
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
                          Icons.wifi_off_outlined,
                          size: 40,
                          color: KoleksiColors.muted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          provider.koleksiError ??
                              'Gagal memuat koleksi tanaman.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: KoleksiColors.muted),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () => provider.loadKoleksi(),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (items.isEmpty)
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
                          style: const TextStyle(color: KoleksiColors.muted),
                        ),
                        const SizedBox(height: 14),
                        if (hasActiveFilter)
                          OutlinedButton(
                            onPressed: () => _resetFilters(provider),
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
        );

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: contentWidth,
            child: isApiMode
                ? RefreshIndicator(
                    onRefresh: () => provider.loadKoleksi(),
                    color: KoleksiColors.leaf,
                    child: scrollView,
                  )
                : scrollView,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.provider != null) {
      return ListenableBuilder(
        listenable: widget.provider!,
        builder: (context, _) => _buildContent(context, widget.provider),
      );
    }
    final provider = _resolveProvider(listen: true);
    return _buildContent(context, provider);
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: KoleksiColors.leafLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KoleksiColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 17,
            color: KoleksiColors.leaf,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12.5, color: KoleksiColors.ink),
            ),
          ),
        ],
      ),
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
