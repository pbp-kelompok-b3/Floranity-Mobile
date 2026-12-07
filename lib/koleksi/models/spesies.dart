import 'package:json_annotation/json_annotation.dart';
import 'package:floranity_mobile/koleksi/models/koleksi_preview_data.dart';

part 'spesies.g.dart';

/// Model JSON untuk entitas spesies katalog dari `/api/v1/katalog/`.
@JsonSerializable(fieldRename: FieldRename.snake)
class Spesies {
  const Spesies({
    this.id = 0,
    this.namaUmum = '',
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

  factory Spesies.fromJson(Map<String, dynamic> json) =>
      _$SpesiesFromJson(json);

  /// Membuat instance [Spesies] dari model preview tahap UI.
  factory Spesies.fromPreviewItem(SpesiesItem item) {
    return Spesies(
      id: item.id,
      namaUmum: item.namaUmum,
      namaIlmiah: item.namaIlmiah,
      famili: item.famili,
      cahaya: item.cahaya,
      penyiraman: item.penyiraman,
      tingkatKesulitan: item.tingkatKesulitan,
      siklus: item.siklus,
      dalamRuangan: item.dalamRuangan,
      deskripsi: item.deskripsi,
      gambar: item.gambar,
    );
  }

  @JsonKey(defaultValue: 0)
  final int id;

  @JsonKey(defaultValue: '')
  final String namaUmum;

  @JsonKey(defaultValue: '')
  final String namaIlmiah;

  @JsonKey(defaultValue: '')
  final String famili;

  @JsonKey(defaultValue: '')
  final String cahaya;

  @JsonKey(defaultValue: '')
  final String penyiraman;

  @JsonKey(defaultValue: '')
  final String tingkatKesulitan;

  @JsonKey(defaultValue: '')
  final String siklus;

  @JsonKey(defaultValue: '')
  final String dalamRuangan;

  @JsonKey(defaultValue: '')
  final String deskripsi;

  @JsonKey(defaultValue: '')
  final String gambar;

  Map<String, dynamic> toJson() => _$SpesiesToJson(this);

  /// Mengonversi ke [SpesiesItem] agar tetap kompatibel dengan widget UI.
  SpesiesItem toPreviewItem() {
    return SpesiesItem(
      id: id,
      namaUmum: namaUmum,
      namaIlmiah: namaIlmiah,
      famili: famili,
      cahaya: cahaya,
      penyiraman: penyiraman,
      tingkatKesulitan: tingkatKesulitan,
      siklus: siklus,
      dalamRuangan: dalamRuangan,
      deskripsi: deskripsi,
      gambar: gambar,
    );
  }
}
