import 'package:json_annotation/json_annotation.dart';

part 'comment.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Comment {
  const Comment({
    this.userId,
    this.userUsername,
    required this.commentId,
    required this.commentBody,
    required this.commentedAtPost,
    required this.createdAt
  });

  factory Comment.fromJson(Map<String, dynamic> json) => _$CommentFromJson(json);

  @JsonKey(name: "user", includeToJson: false)
  final int? userId;
  
  @JsonKey(includeToJson: false)
  final String? userUsername;

  @JsonKey(includeToJson: false)
  final DateTime createdAt;

  @JsonKey(name: "id", includeToJson: false)
  final String commentId;

  @JsonKey(name: "commented_at" ,includeToJson: false)
  final String commentedAtPost;

  final String commentBody;

  Map<String, dynamic> toJson() => _$CommentToJson(this);
}