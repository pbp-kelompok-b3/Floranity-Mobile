import 'package:json_annotation/json_annotation.dart';
import 'package:floranity_mobile/koleksi/models/spesies.dart';

part 'katalog_response.g.dart';

/// Respons paginasi daftar spesies dari `/api/v1/katalog/`.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class KatalogListResponse {
  const KatalogListResponse({
    this.halaman = 1,
    this.adaHalamanBerikut = false,
    this.apiError = false,
    this.results = const <Spesies>[],
  });

  factory KatalogListResponse.fromJson(Map<String, dynamic> json) =>
      _$KatalogListResponseFromJson(json);

  @JsonKey(defaultValue: 1)
  final int halaman;

  @JsonKey(defaultValue: false)
  final bool adaHalamanBerikut;

  @JsonKey(defaultValue: false)
  final bool apiError;

  @JsonKey(defaultValue: <Spesies>[])
  final List<Spesies> results;

  Map<String, dynamic> toJson() => _$KatalogListResponseToJson(this);
}

/// Respons detail satu spesies dari `/api/v1/katalog/<id>/`.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class KatalogDetailResponse {
  const KatalogDetailResponse({
    this.detailTerkunci = false,
    required this.spesies,
  });

  factory KatalogDetailResponse.fromJson(Map<String, dynamic> json) =>
      _$KatalogDetailResponseFromJson(json);

  @JsonKey(defaultValue: false)
  final bool detailTerkunci;

  final Spesies spesies;

  Map<String, dynamic> toJson() => _$KatalogDetailResponseToJson(this);
}
