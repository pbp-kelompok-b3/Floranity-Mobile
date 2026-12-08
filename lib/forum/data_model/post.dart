import 'package:json_annotation/json_annotation.dart';

part 'post.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Post {
    const Post({
        required this.postId,
        required this.postTitle,
        required this.postBody,
        required this.tag,
        required this.createdAt,
        required this.likesCount,
        required this.isUserLikes,
        required this.isUserBookmarks,
        this.authorId,
        this.authorUsername,
    });

    factory Post.fromJson(Map<String, dynamic> json) => _$PostFromJson(json);

    @JsonKey(name: "id", includeToJson: false)
    final String postId;

    @JsonKey(name: "author", includeToJson: false)
    final int? authorId;

    @JsonKey(includeToJson: false)
    final String? authorUsername;

    final String postTitle;
    final String postBody;
    final String tag;

    @JsonKey(includeToJson: false)
    final DateTime createdAt;

    @JsonKey(includeToJson: false)
    final int likesCount;

    @JsonKey(includeToJson: false)
    final bool isUserLikes;

    @JsonKey(includeToJson: false)
    final bool isUserBookmarks;

    Map<String, dynamic> toJson() => _$PostToJson(this);
}