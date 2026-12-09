// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tanaman.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Tanaman _$TanamanFromJson(Map<String, dynamic> json) => Tanaman(
  id: (json['id'] as num?)?.toInt() ?? 0,
  spesiesId: (json['spesies_id'] as num?)?.toInt(),
  namaPanggilan: json['nama_panggilan'] as String? ?? '',
  namaIlmiah: json['nama_ilmiah'] as String? ?? '',
  lokasi: json['lokasi'] as String? ?? '',
  tanggalMulai: json['tanggal_mulai'] as String?,
  cahaya: json['cahaya'] as String? ?? '',
  penyiraman: json['penyiraman'] as String? ?? '',
  tingkatKesulitan: json['tingkat_kesulitan'] as String? ?? '',
  foto: json['foto'] as String? ?? '',
  catatan: json['catatan'] as String? ?? '',
  jumlahJurnal:
      (_readJournalCount(json, 'jumlah_jurnal') as num?)?.toInt() ?? 0,
  dibuatPada: json['dibuat_pada'] as String?,
  diperbaruiPada: json['diperbarui_pada'] as String?,
);

Map<String, dynamic> _$TanamanToJson(Tanaman instance) => <String, dynamic>{
  'id': instance.id,
  'spesies_id': instance.spesiesId,
  'nama_panggilan': instance.namaPanggilan,
  'nama_ilmiah': instance.namaIlmiah,
  'lokasi': instance.lokasi,
  'tanggal_mulai': instance.tanggalMulai,
  'cahaya': instance.cahaya,
  'penyiraman': instance.penyiraman,
  'tingkat_kesulitan': instance.tingkatKesulitan,
  'foto': instance.foto,
  'catatan': instance.catatan,
  'jumlah_jurnal': instance.jumlahJurnal,
  'dibuat_pada': instance.dibuatPada,
  'diperbarui_pada': instance.diperbaruiPada,
};
