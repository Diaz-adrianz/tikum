import 'package:tikum/features/static_data/domain/campus.dart';
import 'package:tikum/features/static_data/domain/category.dart';
import 'package:tikum/features/static_data/domain/major.dart';

class StaticData {
  const StaticData({
    required this.campuses,
    required this.majors,
    required this.categories,
  });

  final List<Campus> campuses;
  final List<Major> majors;
  final List<Category> categories;

  Campus? campusById(int? id) {
    if (id == null) {
      return null;
    }
    for (final campus in campuses) {
      if (campus.id == id) {
        return campus;
      }
    }
    return null;
  }

  Major? majorById(int? id) {
    if (id == null) {
      return null;
    }
    for (final major in majors) {
      if (major.id == id) {
        return major;
      }
    }
    return null;
  }

  Category? categoryById(int? id) {
    if (id == null) {
      return null;
    }
    for (final category in categories) {
      if (category.id == id) {
        return category;
      }
    }
    return null;
  }
}
