// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Comment _$CommentFromJson(Map<String, dynamic> json) => Comment(
  userId: (json['user'] as num?)?.toInt(),
  userUsername: json['user_username'] as String?,
  commentId: json['id'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  commentedAtPost: json['commented_at'] as String?,
  commentBody: json['comment_body'] as String,
);

Map<String, dynamic> _$CommentToJson(Comment instance) => <String, dynamic>{
  'comment_body': instance.commentBody,
};
