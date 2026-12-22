import 'package:tikum/core/utils/datetime.dart';

class EventSummary {
  const EventSummary({
    required this.id,
    required this.creatorId,
    required this.title,
    required this.locationName,
    this.hostAlias,
    this.posterUrl,
    this.categoryId,
    this.campusId,
    this.capacity,
    this.latitude,
    this.longitude,
    this.distanceKm,
    required this.startAt,
    required this.endAt,
    required this.guestCount,
    required this.isJoined,
    this.status = 'published',
  });

  factory EventSummary.fromFeedJson(Map<String, dynamic> json) => EventSummary(
    id: json['id'] as String,
    creatorId: json['creator_id'] as String,
    title: json['title'] as String,
    locationName: json['location_name'] as String,
    hostAlias: _string(json['host_alias']),
    posterUrl: _string(json['poster_url']),
    categoryId: _int(json['category_id']),
    campusId: _int(json['campus_id']),
    capacity: _int(json['capacity']),
    latitude: _double(json['latitude']),
    longitude: _double(json['longitude']),
    distanceKm: _double(json['distance_km']),
    startAt: parseUtc(json['start_at']),
    endAt: parseUtc(json['end_at']),
    guestCount: _int(json['guest_count']) ?? 0,
    isJoined: json['is_joined'] == true,
    status: _string(json['status']) ?? 'published',
  );

  factory EventSummary.fromEventRow(
    Map<String, dynamic> json, {
    bool isJoined = false,
    double? distanceKm,
  }) => EventSummary(
    id: json['id'] as String,
    creatorId: json['creator_id'] as String,
    title: json['title'] as String,
    locationName: json['location_name'] as String,
    hostAlias: _string(json['host_alias']),
    posterUrl: _string(json['poster_url']),
    categoryId: _int(json['category_id']),
    campusId: _int(json['campus_id']),
    capacity: _int(json['capacity']),
    latitude: _double(json['latitude']),
    longitude: _double(json['longitude']),
    distanceKm: distanceKm,
    startAt: parseUtc(json['start_at']),
    endAt: parseUtc(json['end_at']),
    guestCount: _guestCount(json['guests']),
    isJoined: isJoined,
    status: _string(json['status']) ?? 'published',
  );

  final String id;
  final String creatorId;
  final String title;
  final String locationName;
  final String? hostAlias;
  final String? posterUrl;
  final int? categoryId;
  final int? campusId;
  final int? capacity;
  final double? latitude;
  final double? longitude;
  final double? distanceKm;
  final DateTime startAt;
  final DateTime endAt;
  final int guestCount;
  final bool isJoined;
  final String status;

  bool get isCancelled => status == 'cancelled';
}

String? _string(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

int? _int(Object? value) => value is num ? value.toInt() : null;

double? _double(Object? value) => value is num ? value.toDouble() : null;

int _guestCount(Object? value) {
  if (value is List && value.isNotEmpty) {
    return _countEntry(value.first);
  }
  return _countEntry(value);
}

int _countEntry(Object? value) {
  if (value is Map) {
    return _int(value['count']) ?? 0;
  }
  return 0;
}
