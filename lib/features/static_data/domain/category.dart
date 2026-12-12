class Category {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.icon,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    slug: json['slug'] as String,
    icon: json['icon'] as String?,
  );

  final int id;
  final String name;
  final String slug;
  final String? icon;
}
