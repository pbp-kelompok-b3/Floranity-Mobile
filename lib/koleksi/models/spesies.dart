import 'package:json_annotation/json_annotation.dart';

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
}
