import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:floranity_mobile/akun/account_controller.dart';
import 'package:floranity_mobile/akun/services/account_api.dart';
import 'package:floranity_mobile/akun/services/django_session.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';
import 'package:floranity_mobile/koleksi/models/tanaman.dart';

/// Data sampel tanaman untuk pengujian unit dan widget lokal.
const List<Tanaman> sampleTanamanList = [
  Tanaman(
    id: 1,
    spesiesId: 1,
    namaPanggilan: 'Monstera meja belajar',
    namaIlmiah: 'Monstera deliciosa',
    lokasi: 'Meja belajar, dekat jendela timur',
    tanggalMulai: '2026-03-12',
    cahaya: 'Cahaya tidak langsung',
    penyiraman: 'Sedang',
    tingkatKesulitan: 'Mudah',
    catatan: 'Disiram saat dua inci atas media kering. Lap daun dari debu setiap dua minggu.',
    jumlahJurnal: 3,
  ),
  Tanaman(
    id: 2,
    spesiesId: 4,
    namaPanggilan: 'Basil dapur',
    namaIlmiah: 'Ocimum basilicum',
    lokasi: 'Dapur, ambang jendela',
    tanggalMulai: '2026-08-02',
    cahaya: 'Matahari penuh',
    penyiraman: 'Sedang',
    tingkatKesulitan: 'Mudah',
    catatan: 'Ditanam dari biji.',
    jumlahJurnal: 1,
  ),
  Tanaman(
    id: 3,
    spesiesId: 2,
    namaPanggilan: 'Lidah mertua ruang tamu',
    namaIlmiah: 'Sansevieria trifasciata',
    lokasi: 'Ruang tamu',
    tanggalMulai: '2026-01-20',
    cahaya: 'Terang sampai teduh',
    penyiraman: 'Jarang',
    tingkatKesulitan: 'Sangat mudah',
    catatan: 'Tahan kekeringan dan cocok di sudut ruangan.',
    jumlahJurnal: 0,
  ),
];

/// Data sampel spesies untuk pengujian unit, widget, dan fallback lokal.
const List<Spesies> sampleSpesiesList = [
  Spesies(
    id: 1,
    namaUmum: 'Monstera',
    namaIlmiah: 'Monstera deliciosa',
    famili: 'Araceae',
    cahaya: 'Teduh Sebagian',
    penyiraman: 'Rata-rata',
    tingkatKesulitan: 'Mudah',
    siklus: 'Tahunan',
    dalamRuangan: 'Ya',
    deskripsi: 'Tanaman hias berdaun lebar dengan lubang khas. Tumbuh baik di ruangan terang tanpa sinar matahari langsung dan menyukai media yang porous.',
  ),
  Spesies(
    id: 2,
    namaUmum: 'Lidah Mertua',
    namaIlmiah: 'Sansevieria trifasciata',
    famili: 'Asparagaceae',
    cahaya: 'Teduh Sebagian',
    penyiraman: 'Sedikit',
    tingkatKesulitan: 'Sangat mudah',
    siklus: 'Tahunan',
    dalamRuangan: 'Ya',
    deskripsi: 'Tahan kekeringan dan cocok untuk pemula. Siram setelah media benar-benar kering.',
  ),
  Spesies(
    id: 3,
    namaUmum: 'Tomat',
    namaIlmiah: 'Solanum lycopersicum',
    famili: 'Solanaceae',
    cahaya: 'Matahari Penuh',
    penyiraman: 'Sering',
    tingkatKesulitan: 'Sedang',
    siklus: 'Semusim',
    dalamRuangan: 'Tidak',
    deskripsi: 'Butuh sinar matahari penuh minimal enam jam sehari dan penyiraman teratur.',
  ),
  Spesies(
    id: 4,
    namaUmum: 'Basil',
    namaIlmiah: 'Ocimum basilicum',
    famili: 'Lamiaceae',
    cahaya: 'Matahari Penuh',
    penyiraman: 'Rata-rata',
    tingkatKesulitan: 'Mudah',
    siklus: 'Semusim',
    dalamRuangan: 'Ya',
    deskripsi: 'Herba dapur yang cepat tumbuh. Pangkas pucuk agar tidak cepat berbunga.',
  ),
  Spesies(
    id: 5,
    namaUmum: 'Peace Lily',
    namaIlmiah: 'Spathiphyllum wallisii',
    famili: 'Araceae',
    cahaya: 'Teduh Penuh',
    penyiraman: 'Rata-rata',
    tingkatKesulitan: 'Mudah',
    siklus: 'Tahunan',
    dalamRuangan: 'Ya',
    deskripsi: 'Memberi tanda saat kurang air dengan daun yang layu, lalu pulih setelah disiram.',
  ),
  Spesies(
    id: 6,
    namaUmum: 'Kaktus Centong',
    namaIlmiah: 'Opuntia ficus-indica',
    famili: 'Cactaceae',
    cahaya: 'Matahari Penuh',
    penyiraman: 'Tidak perlu',
    tingkatKesulitan: 'Mudah',
    siklus: 'Tahunan',
    dalamRuangan: 'Tidak',
    deskripsi: 'Sukulen tahan panas. Terlalu sering disiram membuat batangnya membusuk.',
  ),
];

Map<String, dynamic> mockProfileJson({
  int userId = 1,
  String username = 'rama',
  String displayName = 'Rama Sanjaya',
}) {
  return <String, dynamic>{
    'user_id': userId,
    'display_name': displayName,
    'bio': '',
    'avatar_url': null,
    'joined_at': '2026-11-25T19:00:00+07:00',
    'initials': username.isNotEmpty ? username[0].toUpperCase() : 'F',
    'username': username,
    'email': '$username@example.test',
  };
}

/// Membungkus [MockClient] ke dalam [DjangoSession] untuk pengujian.
DjangoSession createMockSession(
  MockClientHandler handler, {
  bool autoCsrf = true,
  String baseUrl = 'https://floranity.test',
}) {
  return DjangoSession(
    baseUrl: baseUrl,
    client: MockClient((request) async {
      if (autoCsrf && request.url.path == '/api/v1/akun/csrf/') {
        return http.Response(
          jsonEncode({'csrfToken': 'test-csrf'}),
          200,
          headers: {
            'content-type': 'application/json',
            'set-cookie': 'csrftoken=test-csrf; Path=/',
          },
        );
      }
      return handler(request);
    }),
  );
}

/// Membuat [AccountController] yang sudah login dengan mock endpoint akun.
Future<AccountController> createSignedInAccount({
  MockClientHandler? handler,
  int userId = 1,
  String username = 'rama',
  String displayName = 'Rama Sanjaya',
}) async {
  final profile = mockProfileJson(
    userId: userId,
    username: username,
    displayName: displayName,
  );
  final session = createMockSession((request) async {
    switch (request.url.path) {
      case '/api/v1/akun/login/':
        return http.Response(
          jsonEncode(profile),
          200,
          headers: {
            'content-type': 'application/json',
            'set-cookie': 'csrftoken=test-csrf; Path=/, sessionid=mock-session; HttpOnly; Path=/',
          },
        );
      case '/api/v1/akun/me/':
        return http.Response(
          jsonEncode(profile),
          200,
          headers: {'content-type': 'application/json'},
        );
      case '/api/v1/akun/logout/':
        return http.Response(
          '',
          204,
          headers: {'set-cookie': 'sessionid=""; Max-Age=0; Path=/'},
        );
      default:
        if (handler != null) {
          return handler(request);
        }
        return http.Response('', 404);
    }
  });
  final account = AccountController(AccountApi(session));
  await account.login(username, 'secret123');
  return account;
}
