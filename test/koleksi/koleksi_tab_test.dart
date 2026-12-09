import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floranity_mobile/koleksi/providers/koleksi_provider.dart';
import 'package:floranity_mobile/koleksi/services/koleksi_api_client.dart';
import 'package:floranity_mobile/koleksi/widgets/koleksi_tab.dart';
import 'package:floranity_mobile/koleksi/widgets/tanaman_card.dart';

import 'koleksi_test_fixtures.dart';

KoleksiProvider _sampleKoleksiProvider() {
  final session = createMockSession((request) async {
    final q = (request.url.queryParameters['q'] ?? '').toLowerCase();
    final urut = request.url.queryParameters['urut'] ?? 'terbaru';
    final filtered = sampleTanamanList.where((item) {
      if (q.isEmpty) return true;
      return item.namaPanggilan.toLowerCase().contains(q) ||
          item.namaIlmiah.toLowerCase().contains(q) ||
          item.lokasi.toLowerCase().contains(q);
    }).toList();
    if (urut == 'nama') {
      filtered.sort(
        (a, b) => a.namaPanggilan.toLowerCase().compareTo(
          b.namaPanggilan.toLowerCase(),
        ),
      );
    }
    return http.Response(
      jsonEncode(filtered.map((e) => e.toJson()).toList()),
      200,
    );
  });
  return KoleksiProvider(apiClient: KoleksiApiClient(session));
}

void main() {
  testWidgets('KoleksiTab filters by search query and resets filter', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = _sampleKoleksiProvider();
    addTearDown(provider.apiClient.session.close);
    await provider.loadKoleksi();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KoleksiTab(provider: provider, onSelectTanaman: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Basil dapur'), findsOneWidget);
    expect(find.text('Monstera meja belajar'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Basil');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Basil dapur'), findsOneWidget);
    expect(find.text('Monstera meja belajar'), findsNothing);

    await tester.ensureVisible(find.text('Hapus filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus filter'));
    await tester.pumpAndSettle();

    expect(find.text('Basil dapur'), findsOneWidget);
    expect(find.text('Monstera meja belajar'), findsOneWidget);
  });

  testWidgets('KoleksiTab sorts plants alphabetically with Nama A–Z chip', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = _sampleKoleksiProvider();
    addTearDown(provider.apiClient.session.close);
    await provider.loadKoleksi();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KoleksiTab(provider: provider, onSelectTanaman: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nama A–Z'));
    await tester.pumpAndSettle();

    final firstCard = tester.widget<TanamanCard>(
      find.byType(TanamanCard).first,
    );
    expect(firstCard.tanaman.namaPanggilan, 'Basil dapur');
  });
}
