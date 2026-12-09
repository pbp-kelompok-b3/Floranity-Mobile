// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Profile _$ProfileFromJson(Map<String, dynamic> json) => Profile(
  userId: (json['user_id'] as num).toInt(),
  displayName: json['display_name'] as String,
  bio: json['bio'] as String,
  avatarUrl: json['avatar_url'] as String?,
  initials: json['initials'] as String,
  joinedAt: DateTime.parse(json['joined_at'] as String),
  username: json['username'] as String?,
  email: json['email'] as String?,
);
