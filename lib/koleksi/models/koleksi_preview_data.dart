/// Model sementara untuk tahap UI awal modul Koleksi & Katalog (sebelum
/// integrasi REST API dengan `json_serializable` di tahap berikutnya).
class TanamanItem {
  const TanamanItem({
    required this.id,
    this.spesiesId,
    required this.namaPanggilan,
    this.namaIlmiah = '',
    this.lokasi = '',
    this.tanggalMulai,
    this.cahaya = '',
    this.penyiraman = '',
    this.tingkatKesulitan = '',
    this.foto = '',
    this.catatan = '',
    this.jumlahJurnal = 0,
  });

  final int id;
  final int? spesiesId;
  final String namaPanggilan;
  final String namaIlmiah;
  final String lokasi;
  final String? tanggalMulai;
  final String cahaya;
  final String penyiraman;
  final String tingkatKesulitan;
  final String foto;
  final String catatan;
  final int jumlahJurnal;
}

class SpesiesItem {
  const SpesiesItem({
    required this.id,
    required this.namaUmum,
    this.namaIlmiah = '',
    this.famili = '',
    this.cahaya = '',
    this.penyiraman = '',
    this.tingkatKesulitan = '',
    this.siklus = '',
    this.dalamRuangan = '',
    this.deskripsi = '',
    this.gambar = '',
  });

  final int id;
  final String namaUmum;
  final String namaIlmiah;
  final String famili;
  final String cahaya;
  final String penyiraman;
  final String tingkatKesulitan;
  final String siklus;
  final String dalamRuangan;
  final String deskripsi;
  final String gambar;
}

class FilterOption {
  const FilterOption({required this.code, required this.label});

  final String code;
  final String label;
}

const List<FilterOption> pilihanAir = [
  FilterOption(code: 'frequent', label: 'Sering'),
  FilterOption(code: 'average', label: 'Rata-rata'),
  FilterOption(code: 'minimum', label: 'Sedikit'),
  FilterOption(code: 'none', label: 'Tidak perlu'),
];

const List<FilterOption> pilihanCahaya = [
  FilterOption(code: 'full_sun', label: 'Matahari Penuh'),
  FilterOption(code: 'sun-part_shade', label: 'Matahari Sebagian'),
  FilterOption(code: 'part_shade', label: 'Teduh Sebagian'),
  FilterOption(code: 'full_shade', label: 'Teduh Penuh'),
];

const List<TanamanItem> sampleTanamanList = [
  TanamanItem(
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
  TanamanItem(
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
  TanamanItem(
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

const List<SpesiesItem> sampleSpesiesList = [
  SpesiesItem(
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
  SpesiesItem(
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
  SpesiesItem(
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
  SpesiesItem(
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
  SpesiesItem(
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
  SpesiesItem(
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
