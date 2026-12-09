import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_ui_helpers.dart';
import 'package:floranity_mobile/koleksi/widgets/spesies_card.dart';

/// Tab "Katalog Spesies" dengan pencarian (debounce API), filter kebutuhan air
/// & cahaya, serta paginasi dari [KoleksiProvider].
class KatalogTab extends StatefulWidget {
  const KatalogTab({super.key, required this.onSelectSpesies, this.provider});

  final ValueChanged<Spesies> onSelectSpesies;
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
    final provider = widget.provider ?? context.read<KoleksiProvider>();
    if (!_didTriggerInitialLoad) {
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

  void _onSearchChanged(String value, KoleksiProvider provider) {
    setState(() => _query = value);
    _debounceTimer?.cancel();
    _debounceTimer = Timer(koleksiSearchDebounce, () {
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

  void _clearSearch(KoleksiProvider provider) {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() => _query = '');
    provider.loadKatalog(
      query: '',
      air: _selectedAir,
      cahaya: _selectedCahaya,
      page: 1,
    );
  }

  void _onFilterChanged({
    String? air,
    String? cahaya,
    required KoleksiProvider provider,
  }) {
    _debounceTimer?.cancel();
    setState(() {
      if (air != null) _selectedAir = air;
      if (cahaya != null) _selectedCahaya = cahaya;
    });
    provider.loadKatalog(
      query: _query,
      air: _selectedAir,
      cahaya: _selectedCahaya,
      page: 1,
    );
  }

  void _resetFilters(KoleksiProvider provider) {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedAir = '';
      _selectedCahaya = '';
    });
    provider.loadKatalog(query: '', air: '', cahaya: '', page: 1);
  }

  Widget _buildContent(BuildContext context, KoleksiProvider provider) {
    final items = provider.katalog;
    final isLoading = provider.katalogStatus == KoleksiLoadStatus.loading;
    final isError = provider.katalogStatus == KoleksiLoadStatus.error;
    final hasFilter =
        _query.isNotEmpty ||
        _selectedAir.isNotEmpty ||
        _selectedCahaya.isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth > 1080
            ? 1080.0
            : constraints.maxWidth;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns = koleksiGridColumns((contentWidth - 32) / scale);

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: contentWidth,
            child: RefreshIndicator(
              onRefresh: () => provider.loadKatalog(),
              color: KoleksiColors.leaf,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _searchController,
                            onChanged: (value) =>
                                _onSearchChanged(value, provider),
                            decoration: koleksiInputDecoration(
                              hint: 'Cari spesies (misal: monstera, basil)',
                              radius: 14,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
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
                            ),
                          ),
                          const SizedBox(height: 10),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final stacked =
                                  constraints.maxWidth / scale < 320;
                              final width = stacked
                                  ? constraints.maxWidth
                                  : (constraints.maxWidth - 10) / 2;
                              return Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  SizedBox(
                                    width: width,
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
                                  SizedBox(
                                    width: width,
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
                              );
                            },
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
                          if (provider.katalogFromCache) ...[
                            const KoleksiInfoBanner(
                              icon: Icons.cloud_off_outlined,
                              text: 'Menampilkan data katalog tersimpan (offline).',
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (provider.katalogApiError) ...[
                            const KoleksiInfoBanner(
                              icon: Icons.info_outline,
                              text: 'Layanan Perenual sedang terbatas. Coba lagi beberapa saat lagi.',
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (isLoading && items.isNotEmpty) ...[
                            const ClipRRect(
                              borderRadius: BorderRadius.all(
                                Radius.circular(4),
                              ),
                              child: LinearProgressIndicator(
                                minHeight: 3,
                                color: KoleksiColors.leaf,
                                backgroundColor: KoleksiColors.leafLight,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            'Menampilkan ${items.length} spesies panduan (halaman ${provider.katalogPage}).',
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
                          child: CircularProgressIndicator(
                            color: KoleksiColors.leaf,
                          ),
                        ),
                      ),
                    )
                  else if (isError && items.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      sliver: SliverToBoxAdapter(
                        child: KoleksiStateCard(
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
                        child: KoleksiStateCard(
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
                          mainAxisExtent: 252 + (scale - 1) * 152,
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
                  if (provider.katalogPage > 1 || provider.katalogHasNext)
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
              ),
            ),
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
        builder: (context, _) => _buildContent(context, widget.provider!),
      );
    }
    return _buildContent(context, context.watch<KoleksiProvider>());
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
      decoration: koleksiInputDecoration(
        label: label,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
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
