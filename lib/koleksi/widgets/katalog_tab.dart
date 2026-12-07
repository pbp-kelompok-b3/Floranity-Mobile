import 'package:flutter/material.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';
import 'package:floranity_mobile/koleksi/theme/koleksi_theme.dart';
import 'package:floranity_mobile/koleksi/widgets/spesies_card.dart';

/// Tab "Katalog Spesies" dengan pencarian, filter kebutuhan air & cahaya, dan grid responsif.
class KatalogTab extends StatefulWidget {
  const KatalogTab({super.key, required this.onSelectSpesies});

  final ValueChanged<SpesiesItem> onSelectSpesies;

  @override
  State<KatalogTab> createState() => _KatalogTabState();
}

class _KatalogTabState extends State<KatalogTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedAir = '';
  String _selectedCahaya = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  List<SpesiesItem> get _filteredSpesies {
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

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedAir = '';
      _selectedCahaya = '';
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
    final items = _filteredSpesies;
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
                        TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          decoration: InputDecoration(
                            hintText: 'Cari spesies (misal: monstera, basil)',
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
                        Row(
                          children: [
                            Expanded(
                              child: _FilterDropdown(
                                label: 'Kebutuhan air',
                                value: _selectedAir,
                                options: pilihanAir,
                                allLabel: 'Semua air',
                                onChanged: (val) =>
                                    setState(() => _selectedAir = val ?? ''),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _FilterDropdown(
                                label: 'Kebutuhan cahaya',
                                value: _selectedCahaya,
                                options: pilihanCahaya,
                                allLabel: 'Semua cahaya',
                                onChanged: (val) =>
                                    setState(() => _selectedCahaya = val ?? ''),
                              ),
                            ),
                          ],
                        ),
                        if (hasFilter) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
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
                          ),
                        ] else
                          const SizedBox(height: 8),
                        Text(
                          'Menampilkan ${items.length} spesies panduan.',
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
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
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
                              Icons.eco_outlined,
                              size: 40,
                              color: KoleksiColors.muted,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Tidak ada spesies yang cocok dengan pencarian dan filter yang dipakai.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: KoleksiColors.muted),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton(
                              onPressed: _resetFilters,
                              child: const Text('Hapus filter'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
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
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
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
