import 'package:json_annotation/json_annotation.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';

part 'tanaman.g.dart';

const Object _tanamanUnset = Object();

/// Model JSON untuk entitas tanaman koleksi pribadi dari API `/api/v1/koleksi/`.
@JsonSerializable(fieldRename: FieldRename.snake)
class Tanaman {
  const Tanaman({
    this.id = 0,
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
    this.dibuatPada,
    this.diperbaruiPada,
  });

  factory Tanaman.fromJson(Map<String, dynamic> json) =>
      _$TanamanFromJson(json);

  /// Membuat instance [Tanaman] dari model preview tahap UI.
  factory Tanaman.fromPreviewItem(TanamanItem item) {
    return Tanaman(
      id: item.id,
      spesiesId: item.spesiesId,
      namaPanggilan: item.namaPanggilan,
      namaIlmiah: item.namaIlmiah,
      lokasi: item.lokasi,
      tanggalMulai: item.tanggalMulai,
      cahaya: item.cahaya,
      penyiraman: item.penyiraman,
      tingkatKesulitan: item.tingkatKesulitan,
      foto: item.foto,
      catatan: item.catatan,
      jumlahJurnal: item.jumlahJurnal,
    );
  }

  @JsonKey(defaultValue: 0)
  final int id;

  final int? spesiesId;

  @JsonKey(defaultValue: '')
  final String namaPanggilan;

  @JsonKey(defaultValue: '')
  final String namaIlmiah;

  @JsonKey(defaultValue: '')
  final String lokasi;

  final String? tanggalMulai;

  @JsonKey(defaultValue: '')
  final String cahaya;

  @JsonKey(defaultValue: '')
  final String penyiraman;

  @JsonKey(defaultValue: '')
  final String tingkatKesulitan;

  @JsonKey(defaultValue: '')
  final String foto;

  @JsonKey(defaultValue: '')
  final String catatan;

  @JsonKey(defaultValue: 0)
  final int jumlahJurnal;

  final String? dibuatPada;

  final String? diperbaruiPada;

  Map<String, dynamic> toJson() => _$TanamanToJson(this);

  /// Mengembalikan payload writable untuk permintaan POST/PUT/PATCH ke API.
  Map<String, dynamic> toPayloadJson() {
    return <String, dynamic>{
      if (spesiesId != null) 'spesies_id': spesiesId,
      'nama_panggilan': namaPanggilan,
      'nama_ilmiah': namaIlmiah,
      'lokasi': lokasi,
      'tanggal_mulai': tanggalMulai,
      'cahaya': cahaya,
      'penyiraman': penyiraman,
      'tingkat_kesulitan': tingkatKesulitan,
      'foto': foto,
      'catatan': catatan,
    };
  }

  /// Membuat salinan [Tanaman] dengan field tertentu yang diperbarui.
  Tanaman copyWith({
    int? id,
    Object? spesiesId = _tanamanUnset,
    String? namaPanggilan,
    String? namaIlmiah,
    String? lokasi,
    Object? tanggalMulai = _tanamanUnset,
    String? cahaya,
    String? penyiraman,
    String? tingkatKesulitan,
    String? foto,
    String? catatan,
    int? jumlahJurnal,
    Object? dibuatPada = _tanamanUnset,
    Object? diperbaruiPada = _tanamanUnset,
  }) {
    return Tanaman(
      id: id ?? this.id,
      spesiesId: identical(spesiesId, _tanamanUnset)
          ? this.spesiesId
          : spesiesId as int?,
      namaPanggilan: namaPanggilan ?? this.namaPanggilan,
      namaIlmiah: namaIlmiah ?? this.namaIlmiah,
      lokasi: lokasi ?? this.lokasi,
      tanggalMulai: identical(tanggalMulai, _tanamanUnset)
          ? this.tanggalMulai
          : tanggalMulai as String?,
      cahaya: cahaya ?? this.cahaya,
      penyiraman: penyiraman ?? this.penyiraman,
      tingkatKesulitan: tingkatKesulitan ?? this.tingkatKesulitan,
      foto: foto ?? this.foto,
      catatan: catatan ?? this.catatan,
      jumlahJurnal: jumlahJurnal ?? this.jumlahJurnal,
      dibuatPada: identical(dibuatPada, _tanamanUnset)
          ? this.dibuatPada
          : dibuatPada as String?,
      diperbaruiPada: identical(diperbaruiPada, _tanamanUnset)
          ? this.diperbaruiPada
          : diperbaruiPada as String?,
    );
  }

  /// Mengonversi ke [TanamanItem] agar tetap kompatibel dengan widget UI.
  TanamanItem toPreviewItem() {
    return TanamanItem(
      id: id,
      spesiesId: spesiesId,
      namaPanggilan: namaPanggilan,
      namaIlmiah: namaIlmiah,
      lokasi: lokasi,
      tanggalMulai: tanggalMulai,
      cahaya: cahaya,
      penyiraman: penyiraman,
      tingkatKesulitan: tingkatKesulitan,
      foto: foto,
      catatan: catatan,
      jumlahJurnal: jumlahJurnal,
    );
  }
}
