class Campus {
  const Campus({
    required this.id,
    required this.name,
    this.shortName,
    this.city,
    this.latitude,
    this.longitude,
  });

  factory Campus.fromJson(Map<String, dynamic> json) => Campus(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    shortName: json['short_name'] as String?,
    city: json['city'] as String?,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );

  final int id;
  final String name;
  final String? shortName;
  final String? city;
  final double? latitude;
  final double? longitude;

  bool get hasCoordinates => latitude != null && longitude != null;
}
