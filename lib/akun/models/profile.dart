import 'package:json_annotation/json_annotation.dart';

part 'profile.g.dart';

@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class Profile {
  const Profile({
    required this.userId,
    required this.displayName,
    required this.bio,
    required this.avatarUrl,
    required this.initials,
    required this.joinedAt,
    this.username,
    this.email,
  });

  final int userId;
  final String displayName;
  final String bio;
  final String? avatarUrl;
  final String initials;
  final DateTime joinedAt;
  final String? username;
  final String? email;

  factory Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);
}
