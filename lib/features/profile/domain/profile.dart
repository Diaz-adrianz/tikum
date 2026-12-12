class Profile {
  const Profile({
    required this.id,
    this.fullName,
    this.studentNumber,
    this.majorId,
    this.faculty,
    this.campusId,
    this.avatarUrl,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    fullName: _string(json['full_name']),
    studentNumber: _string(json['student_number']),
    majorId: _int(json['major_id']),
    faculty: _string(json['faculty']),
    campusId: _int(json['campus_id']),
    avatarUrl: _string(json['avatar_url']),
  );

  final String id;
  final String? fullName;
  final String? studentNumber;
  final int? majorId;
  final String? faculty;
  final int? campusId;
  final String? avatarUrl;

  bool get isComplete =>
      (fullName?.trim().isNotEmpty ?? false) && campusId != null;
}

class ProfilePatch {
  const ProfilePatch({
    this.fullName,
    this.studentNumber,
    this.majorId,
    this.faculty,
    this.campusId,
  });

  final String? fullName;
  final String? studentNumber;
  final int? majorId;
  final String? faculty;
  final int? campusId;

  Map<String, Object?> toJson() => {
    if (fullName != null) 'full_name': fullName,
    if (studentNumber != null) 'student_number': studentNumber,
    if (majorId != null) 'major_id': majorId,
    if (faculty != null) 'faculty': faculty,
    if (campusId != null) 'campus_id': campusId,
  };
}

String? _string(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

int? _int(Object? value) => value is num ? value.toInt() : null;
