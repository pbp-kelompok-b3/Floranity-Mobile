// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'post.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Post _$PostFromJson(Map<String, dynamic> json) => Post(
  postTitle: json['post_title'] as String,
  postBody: json['post_body'] as String,
  tag: $enumDecode(
    _$PostTagEnumMap,
    json['tag'],
    unknownValue: PostTag.question,
  ),
  isUserLikes: json['is_user_likes'] as bool?,
  isUserBookmarks: json['is_user_bookmarks'] as bool?,
  likesCount: (json['likes_count'] as num?)?.toInt(),
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  postId: json['id'] as String?,
  authorId: (json['author'] as num?)?.toInt(),
  authorUsername: json['author_username'] as String?,
);

Map<String, dynamic> _$PostToJson(Post instance) => <String, dynamic>{
  'post_title': instance.postTitle,
  'post_body': instance.postBody,
  'tag': _$PostTagEnumMap[instance.tag]!,
};

const _$PostTagEnumMap = {
  PostTag.question: 'question',
  PostTag.tips: 'tips',
  PostTag.showcase: 'showcase',
};
