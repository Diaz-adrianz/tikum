import 'package:flutter/foundation.dart';

class EventFilters {
  EventFilters({
    List<int> categoryIds = const [],
    List<int> campusIds = const [],
    List<int> majorIds = const [],
  }) : categoryIds = List.unmodifiable(categoryIds),
       campusIds = List.unmodifiable(campusIds),
       majorIds = List.unmodifiable(majorIds);

  final List<int> categoryIds;
  final List<int> campusIds;
  final List<int> majorIds;

  bool get isEmpty =>
      categoryIds.isEmpty && campusIds.isEmpty && majorIds.isEmpty;

  EventFilters copyWith({
    List<int>? categoryIds,
    List<int>? campusIds,
    List<int>? majorIds,
  }) => EventFilters(
    categoryIds: categoryIds ?? this.categoryIds,
    campusIds: campusIds ?? this.campusIds,
    majorIds: majorIds ?? this.majorIds,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventFilters &&
          listEquals(other.categoryIds, categoryIds) &&
          listEquals(other.campusIds, campusIds) &&
          listEquals(other.majorIds, majorIds);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(categoryIds),
    Object.hashAll(campusIds),
    Object.hashAll(majorIds),
  );
}
