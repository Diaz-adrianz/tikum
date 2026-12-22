import 'package:tikum/core/utils/datetime.dart';

class Event {
  const Event({
    required this.id,
    required this.creatorId,
    this.hostAlias,
    this.categoryId,
    this.campusId,
    required this.title,
    this.description,
    this.posterUrl,
    this.formUrl,
    required this.requiresForm,
    required this.locationName,
    this.locationDetail,
    this.latitude,
    this.longitude,
    this.mapPlaceId,
    required this.startAt,
    required this.endAt,
    this.registrationDeadline,
    this.capacity,
    this.status = 'published',
  });

  factory Event.fromJson(Map<String, dynamic> json) => Event(
    id: json['id'] as String,
    creatorId: json['creator_id'] as String,
    hostAlias: _string(json['host_alias']),
    categoryId: _int(json['category_id']),
    campusId: _int(json['campus_id']),
    title: json['title'] as String,
    description: _string(json['description']),
    posterUrl: _string(json['poster_url']),
    formUrl: _string(json['form_url']),
    requiresForm: json['requires_form'] == true,
    locationName: json['location_name'] as String,
    locationDetail: _string(json['location_detail']),
    latitude: _double(json['latitude']),
    longitude: _double(json['longitude']),
    mapPlaceId: _string(json['map_place_id']),
    startAt: parseUtc(json['start_at']),
    endAt: parseUtc(json['end_at']),
    registrationDeadline: _date(json['registration_deadline']),
    capacity: _int(json['capacity']),
    status: _string(json['status']) ?? 'published',
  );

  final String id;
  final String creatorId;
  final String? hostAlias;
  final int? categoryId;
  final int? campusId;
  final String title;
  final String? description;
  final String? posterUrl;
  final String? formUrl;
  final bool requiresForm;
  final String locationName;
  final String? locationDetail;
  final double? latitude;
  final double? longitude;
  final String? mapPlaceId;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime? registrationDeadline;
  final int? capacity;
  final String status;

  bool get isCancelled => status == 'cancelled';

  bool get hasCoordinates => latitude != null && longitude != null;
}

String? _string(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

int? _int(Object? value) => value is num ? value.toInt() : null;

double? _double(Object? value) => value is num ? value.toDouble() : null;

DateTime? _date(Object? value) => value == null ? null : parseUtc(value);
