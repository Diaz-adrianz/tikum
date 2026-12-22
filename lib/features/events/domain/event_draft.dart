class EventDraft {
  EventDraft({
    required this.creatorId,
    this.hostAlias,
    this.categoryId,
    this.campusId,
    required this.title,
    this.description,
    this.formUrl,
    this.requiresForm = false,
    required this.locationName,
    this.locationDetail,
    this.latitude,
    this.longitude,
    this.mapPlaceId,
    required this.startAt,
    required this.endAt,
    this.registrationDeadline,
    this.capacity,
    this.status,
    List<int> majorIds = const [],
  }) : majorIds = List.unmodifiable(majorIds);

  final String creatorId;
  final String? hostAlias;
  final int? categoryId;
  final int? campusId;
  final String title;
  final String? description;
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
  final String? status;
  final List<int> majorIds;

  Map<String, Object?> toJson() => {
    'creator_id': creatorId,
    'host_alias': hostAlias,
    'category_id': categoryId,
    'campus_id': campusId,
    'title': title,
    'description': description,
    'form_url': formUrl,
    'requires_form': requiresForm,
    'location_name': locationName,
    'location_detail': locationDetail,
    'latitude': latitude,
    'longitude': longitude,
    'map_place_id': mapPlaceId,
    'start_at': startAt.toUtc().toIso8601String(),
    'end_at': endAt.toUtc().toIso8601String(),
    'registration_deadline': registrationDeadline?.toUtc().toIso8601String(),
    'capacity': capacity,
    if (status != null) 'status': status,
  };
}
