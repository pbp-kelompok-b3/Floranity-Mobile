import 'package:flutter/material.dart';

import '../../akun/services/django_session.dart';
import '../../koleksi/models/katalog_response.dart';
import '../../koleksi/services/koleksi_api_client.dart';
import '../../koleksi/theme/koleksi_theme.dart';
import 'home_panel.dart';

class CatalogPreview extends StatefulWidget {
  const CatalogPreview({
    super.key,
    required this.session,
    required this.active,
    required this.onCatalog,
  });

  final DjangoSession session;
  final bool active;
  final VoidCallback onCatalog;

  @override
  State<CatalogPreview> createState() => _CatalogPreviewState();
}

class _CatalogPreviewState extends State<CatalogPreview> {
  Future<KatalogListResponse>? _catalog;

  @override
  void initState() {
    super.initState();
    if (widget.active) _catalog = _load();
  }

  @override
  void didUpdateWidget(covariant CatalogPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.session != oldWidget.session) _catalog = null;
    if (widget.active) _catalog ??= _load();
  }

  Future<KatalogListResponse> _load() =>
      KoleksiApiClient(widget.session).fetchKatalog();

  @override
  Widget build(BuildContext context) => FutureBuilder<KatalogListResponse>(
    future: _catalog,
    builder: (context, snapshot) {
      final catalog = snapshot.data;
      final message = switch (snapshot) {
        AsyncSnapshot(
          connectionState: ConnectionState.none || ConnectionState.waiting,
        ) =>
          'Memuat spesies…',
        _ when snapshot.hasError || catalog?.apiError == true =>
          'Pratinjau katalog gagal dimuat.',
        _ when catalog?.results.isEmpty != false =>
          'Belum ada spesies untuk ditampilkan.',
        _ => null,
      };
      return HomePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HomeHeading('Spesies pilihan'),
            if (message case final text?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Semantics(liveRegion: true, child: Text(text)),
              )
            else
              for (final species in catalog!.results.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.eco_outlined,
                    color: KoleksiColors.leaf,
                  ),
                  title: Text(species.namaUmum),
                  subtitle: Text(species.namaIlmiah),
                ),
            Wrap(
              children: [
                TextButton(
                  onPressed: widget.onCatalog,
                  child: const Text('Katalog Spesies'),
                ),
                if (snapshot.hasError || catalog?.apiError == true)
                  TextButton(
                    onPressed: () => setState(() => _catalog = _load()),
                    child: const Text('Coba lagi'),
                  ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
