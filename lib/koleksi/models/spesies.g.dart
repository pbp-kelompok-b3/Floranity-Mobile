// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spesies.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Spesies _$SpesiesFromJson(Map<String, dynamic> json) => Spesies(
  id: (json['id'] as num?)?.toInt() ?? 0,
  namaUmum: json['nama_umum'] as String? ?? '',
  namaIlmiah: json['nama_ilmiah'] as String? ?? '',
  famili: json['famili'] as String? ?? '',
  cahaya: json['cahaya'] as String? ?? '',
  penyiraman: json['penyiraman'] as String? ?? '',
  tingkatKesulitan: json['tingkat_kesulitan'] as String? ?? '',
  siklus: json['siklus'] as String? ?? '',
  dalamRuangan: json['dalam_ruangan'] as String? ?? '',
  deskripsi: json['deskripsi'] as String? ?? '',
  gambar: json['gambar'] as String? ?? '',
);

Map<String, dynamic> _$SpesiesToJson(Spesies instance) => <String, dynamic>{
  'id': instance.id,
  'nama_umum': instance.namaUmum,
  'nama_ilmiah': instance.namaIlmiah,
  'famili': instance.famili,
  'cahaya': instance.cahaya,
  'penyiraman': instance.penyiraman,
  'tingkat_kesulitan': instance.tingkatKesulitan,
  'siklus': instance.siklus,
  'dalam_ruangan': instance.dalamRuangan,
  'deskripsi': instance.deskripsi,
  'gambar': instance.gambar,
};
