import 'package:tikum/core/utils/datetime.dart';

class Guest {
  const Guest({
    required this.userId,
    this.fullName,
    this.avatarUrl,
    this.message,
    required this.joinedAt,
  });

  factory Guest.fromJson(Map<String, dynamic> json) {
    final profile = _profile(json['profiles']);
    return Guest(
      userId: json['user_id'] as String,
      fullName: _string(profile?['full_name']),
      avatarUrl: _string(profile?['avatar_url']),
      message: _string(json['message']),
      joinedAt: parseUtc(json['joined_at']),
    );
  }

  final String userId;
  final String? fullName;
  final String? avatarUrl;
  final String? message;
  final DateTime joinedAt;
}

Map<String, dynamic>? _profile(Object? value) {
  if (value is Map) {
    return value.cast<String, dynamic>();
  }
  if (value is List && value.isNotEmpty && value.first is Map) {
    return (value.first as Map).cast<String, dynamic>();
  }
  return null;
}

String? _string(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;
