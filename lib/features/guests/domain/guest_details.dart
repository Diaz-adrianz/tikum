import 'package:tikum/core/utils/datetime.dart';

class GuestDetails {
  const GuestDetails({
    required this.userId,
    this.fullName,
    this.studentNumber,
    this.faculty,
    this.message,
    required this.formCompleted,
    required this.joinedAt,
  });

  factory GuestDetails.fromJson(Map<String, dynamic> json) => GuestDetails(
    userId: json['user_id'] as String,
    fullName: _string(json['full_name']),
    studentNumber: _string(json['student_number']),
    faculty: _string(json['faculty']),
    message: _string(json['message']),
    formCompleted: json['form_completed'] == true,
    joinedAt: parseUtc(json['joined_at']),
  );

  final String userId;
  final String? fullName;
  final String? studentNumber;
  final String? faculty;
  final String? message;
  final bool formCompleted;
  final DateTime joinedAt;
}

String? _string(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;
