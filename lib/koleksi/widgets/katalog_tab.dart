import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:floranity_mobile/koleksi/config/koleksi_config.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/spesies_card.dart';

/// Tab "Katalog Spesies" dengan pencarian (debounce API), filter kebutuhan air
/// & cahaya, paginasi, serta fallback mode preview lokal.
class KatalogTab extends StatefulWidget {
  const KatalogTab({super.key, required this.onSelectSpesies, this.provider});

  final ValueChanged<SpesiesItem> onSelectSpesies;
  final KoleksiProvider? provider;

  @override
  State<KatalogTab> createState() => _KatalogTabState();
}

class _KatalogTabState extends State<KatalogTab> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;
  String _query = '';
  String _selectedAir = '';
  String _selectedCahaya = '';
  bool _didTriggerInitialLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = _resolveProvider(listen: false);
    if (provider != null && !_didTriggerInitialLoad) {
      _didTriggerInitialLoad = true;
      if (provider.katalogStatus == KoleksiLoadStatus.idle) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            provider.loadKatalog();
          }
        });
      }
    }
  }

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
    try {
      return listen
          ? context.watch<KoleksiProvider>()
          : context.read<KoleksiProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  static const Map<String, Set<String>> _airLabels = {
    'frequent': {'sering'},
    'average': {'rata-rata', 'sedang'},
    'minimum': {'sedikit', 'jarang'},
    'none': {'tidak perlu', 'sangat jarang', 'tidak ada'},
  };

  static const Map<String, Set<String>> _cahayaLabels = {
    'full_sun': {'matahari penuh'},
    'sun-part_shade': {'matahari sebagian'},
    'part_shade': {'teduh sebagian', 'cahaya tidak langsung'},
    'full_shade': {'teduh penuh', 'cahaya rendah'},
  };

  List<SpesiesItem> get _filteredLocalSpesies {
    final q = _query.trim().toLowerCase();
    return sampleSpesiesList.where((spesies) {
      if (q.isNotEmpty) {
        final matchName =
            spesies.namaUmum.toLowerCase().contains(q) ||
            spesies.namaIlmiah.toLowerCase().contains(q);
        if (!matchName) return false;
      }
      if (_selectedAir.isNotEmpty) {
        final allowed = _airLabels[_selectedAir] ?? const {};
        if (!allowed.contains(spesies.penyiraman.toLowerCase())) {
          return false;
        }
      }
      if (_selectedCahaya.isNotEmpty) {
        final allowed = _cahayaLabels[_selectedCahaya] ?? const {};
        if (!allowed.contains(spesies.cahaya.toLowerCase())) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  void _onSearchChanged(String value, KoleksiProvider? provider) {
    setState(() => _query = value);
    if (provider == null) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(KoleksiConfig.searchDebounce, () {
      if (mounted) {
        provider.loadKatalog(
          query: _query,
          air: _selectedAir,
          cahaya: _selectedCahaya,
          page: 1,
        );
      }
    });
  }

  void _clearSearch(KoleksiProvider? provider) {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() => _query = '');
    provider?.loadKatalog(
      query: '',
      air: _selectedAir,
      cahaya: _selectedCahaya,
      page: 1,
    );
  }

  void _onFilterChanged({
    String? air,
    String? cahaya,
    KoleksiProvider? provider,
  }) {
    _debounceTimer?.cancel();
    setState(() {
      if (air != null) _selectedAir = air;
      if (cahaya != null) _selectedCahaya = cahaya;
    });
    provider?.loadKatalog(
      query: _query,
      air: _selectedAir,
      cahaya: _selectedCahaya,
      page: 1,
    );
  }

  void _resetFilters(KoleksiProvider? provider) {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedAir = '';
      _selectedCahaya = '';
    });
    provider?.loadKatalog(query: '', air: '', cahaya: '', page: 1);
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
        ? provider.katalog.map((s) => s.toPreviewItem()).toList()
        : _filteredLocalSpesies;
    final isLoading =
        isApiMode && provider.katalogStatus == KoleksiLoadStatus.loading;
    final isError =
        isApiMode && provider.katalogStatus == KoleksiLoadStatus.error;
    final hasFilter =
        _query.isNotEmpty ||
        _selectedAir.isNotEmpty ||
        _selectedCahaya.isNotEmpty;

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
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => _onSearchChanged(value, provider),
                      decoration: InputDecoration(
                        hintText: 'Cari spesies (misal: monstera, basil)',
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
                    Row(
                      children: [
                        Expanded(
                          child: _FilterDropdown(
                            key: ValueKey('air-$_selectedAir'),
                            label: 'Kebutuhan air',
                            value: _selectedAir,
                            options: pilihanAir,
                            allLabel: 'Semua air',
                            onChanged: (val) => _onFilterChanged(
                              air: val ?? '',
                              provider: provider,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FilterDropdown(
                            key: ValueKey('cahaya-$_selectedCahaya'),
                            label: 'Kebutuhan cahaya',
                            value: _selectedCahaya,
                            options: pilihanCahaya,
                            allLabel: 'Semua cahaya',
                            onChanged: (val) => _onFilterChanged(
                              cahaya: val ?? '',
                              provider: provider,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (hasFilter) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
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
                      ),
                    ] else
                      const SizedBox(height: 8),
                    if (isApiMode && provider.katalogFromCache) ...[
                      const _InfoBanner(
                        icon: Icons.cloud_off_outlined,
                        text: 'Menampilkan data katalog tersimpan (offline).',
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (isApiMode && provider.katalogApiError) ...[
                      const _InfoBanner(
                        icon: Icons.info_outline,
                        text: 'Layanan Perenual sedang terbatas, menampilkan data cadangan.',
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (isLoading && items.isNotEmpty) ...[
                      const ClipRRect(
                        borderRadius: BorderRadius.all(Radius.circular(4)),
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          color: KoleksiColors.leaf,
                          backgroundColor: KoleksiColors.leafLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      isApiMode
                          ? 'Menampilkan ${items.length} spesies panduan (halaman ${provider.katalogPage}).'
                          : 'Menampilkan ${items.length} spesies panduan.',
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
                padding: EdgeInsets.fromLTRB(16, 28, 16, 28),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: CircularProgressIndicator(color: KoleksiColors.leaf),
                  ),
                ),
              )
            else if (isError && items.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                sliver: SliverToBoxAdapter(
                  child: _StateCard(
                    icon: Icons.wifi_off_outlined,
                    message:
                        provider.katalogError ??
                        'Gagal memuat katalog spesies.',
                    actionLabel: 'Coba lagi',
                    onAction: () => provider.loadKatalog(),
                  ),
                ),
              )
            else if (items.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                sliver: SliverToBoxAdapter(
                  child: _StateCard(
                    icon: Icons.eco_outlined,
                    message: 'Tidak ada spesies yang cocok dengan pencarian dan filter yang dipakai.',
                    actionLabel: 'Hapus filter',
                    onAction: () => _resetFilters(provider),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 252,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final spesies = items[index];
                    return SpesiesCard(
                      spesies: spesies,
                      onTap: () => widget.onSelectSpesies(spesies),
                    );
                  }, childCount: items.length),
                ),
              ),
            if (isApiMode &&
                (provider.katalogPage > 1 || provider.katalogHasNext))
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                sliver: SliverToBoxAdapter(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: provider.katalogPage > 1 && !isLoading
                            ? () => provider.loadKatalog(
                                page: provider.katalogPage - 1,
                              )
                            : null,
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Sebelumnya'),
                      ),
                      Text(
                        'Halaman ${provider.katalogPage}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: KoleksiColors.leaf,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: provider.katalogHasNext && !isLoading
                            ? () => provider.loadKatalog(
                                page: provider.katalogPage + 1,
                              )
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        iconAlignment: IconAlignment.end,
                        label: const Text('Berikutnya'),
                      ),
                    ],
                  ),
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
                    onRefresh: () => provider.loadKatalog(),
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

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});

  final IconData icon;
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
          Icon(icon, size: 17, color: KoleksiColors.leaf),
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

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: KoleksiColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KoleksiColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: KoleksiColors.muted),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: KoleksiColors.muted),
          ),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.allLabel,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<FilterOption> options;
  final String allLabel;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12.5, color: KoleksiColors.muted),
        filled: true,
        fillColor: KoleksiColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KoleksiColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: KoleksiColors.border),
        ),
      ),
      items: [
        DropdownMenuItem<String>(
          value: '',
          child: Text(allLabel, overflow: TextOverflow.ellipsis),
        ),
        for (final option in options)
          DropdownMenuItem<String>(
            value: option.code,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
