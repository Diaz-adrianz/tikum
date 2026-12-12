class Major {
  const Major({required this.id, required this.name});

  factory Major.fromJson(Map<String, dynamic> json) =>
      Major(id: (json['id'] as num).toInt(), name: json['name'] as String);

  final int id;
  final String name;
}
