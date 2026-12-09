// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'katalog_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

KatalogListResponse _$KatalogListResponseFromJson(Map<String, dynamic> json) =>
    KatalogListResponse(
      halaman: (json['halaman'] as num?)?.toInt() ?? 1,
      adaHalamanBerikut: json['ada_halaman_berikut'] as bool? ?? false,
      apiError: json['api_error'] as bool? ?? false,
      results:
          (json['results'] as List<dynamic>?)
              ?.map((e) => Spesies.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );

Map<String, dynamic> _$KatalogListResponseToJson(
  KatalogListResponse instance,
) => <String, dynamic>{
  'halaman': instance.halaman,
  'ada_halaman_berikut': instance.adaHalamanBerikut,
  'api_error': instance.apiError,
  'results': instance.results.map((e) => e.toJson()).toList(),
};

KatalogDetailResponse _$KatalogDetailResponseFromJson(
  Map<String, dynamic> json,
) => KatalogDetailResponse(
  detailTerkunci: json['detail_terkunci'] as bool? ?? false,
  spesies: Spesies.fromJson(json['spesies'] as Map<String, dynamic>),
);

Map<String, dynamic> _$KatalogDetailResponseToJson(
  KatalogDetailResponse instance,
) => <String, dynamic>{
  'detail_terkunci': instance.detailTerkunci,
  'spesies': instance.spesies.toJson(),
};
