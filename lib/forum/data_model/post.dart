import 'package:json_annotation/json_annotation.dart';

part 'post.g.dart';

enum PostTag {
  @JsonValue('question')
  question(label: "Pertanyaan"),
  @JsonValue('tips')
  tips(label: "Tips"),
  @JsonValue('showcase')
  showcase(label: "Showcase");

  const PostTag({required this.label});
  final String label;
}

@JsonSerializable(fieldRename: FieldRename.snake)
class Post {
    const Post({
        required this.postTitle,
        required this.postBody,
        required this.tag,
        this.isUserLikes,
        this.isUserBookmarks,
        this.likesCount,
        this.createdAt,
        this.postId,
        this.authorId,
        this.authorUsername,
    });

    factory Post.fromJson(Map<String, dynamic> json) => _$PostFromJson(json);

    @JsonKey(name: "id", includeToJson: false)
    final String? postId;

    @JsonKey(name: "author", includeToJson: false)
    final int? authorId;

    @JsonKey(includeToJson: false)
    final String? authorUsername;

    final String postTitle;
    final String postBody;

    @JsonKey(unknownEnumValue: PostTag.question)
    final PostTag tag;

    @JsonKey(includeToJson: false)
    final DateTime? createdAt;

    @JsonKey(includeToJson: false)
    final int? likesCount;

    @JsonKey(includeToJson: false)
    final bool? isUserLikes;

    @JsonKey(includeToJson: false)
    final bool? isUserBookmarks;

    Map<String, dynamic> toJson() => _$PostToJson(this);
}