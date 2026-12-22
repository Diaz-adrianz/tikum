import 'package:flutter/foundation.dart';
import 'package:tikum/features/events/domain/feed_sort.dart';

const Object _unset = Object();

class EventFeedQuery {
  EventFeedQuery({
    this.search = '',
    List<int> categoryIds = const [],
    List<int> campusIds = const [],
    List<int> majorIds = const [],
    this.from,
    this.to,
    this.onlyMapped = false,
    this.userLat,
    this.userLng,
    this.sort = FeedSort.distance,
    this.limit = 50,
    this.offset = 0,
  }) : categoryIds = List.unmodifiable(categoryIds),
       campusIds = List.unmodifiable(campusIds),
       majorIds = List.unmodifiable(majorIds);

  final String search;
  final List<int> categoryIds;
  final List<int> campusIds;
  final List<int> majorIds;
  final DateTime? from;
  final DateTime? to;
  final bool onlyMapped;
  final double? userLat;
  final double? userLng;
  final FeedSort sort;
  final int limit;
  final int offset;

  EventFeedQuery copyWith({
    String? search,
    List<int>? categoryIds,
    List<int>? campusIds,
    List<int>? majorIds,
    Object? from = _unset,
    Object? to = _unset,
    bool? onlyMapped,
    Object? userLat = _unset,
    Object? userLng = _unset,
    FeedSort? sort,
    int? limit,
    int? offset,
  }) => EventFeedQuery(
    search: search ?? this.search,
    categoryIds: categoryIds ?? this.categoryIds,
    campusIds: campusIds ?? this.campusIds,
    majorIds: majorIds ?? this.majorIds,
    from: identical(from, _unset) ? this.from : from as DateTime?,
    to: identical(to, _unset) ? this.to : to as DateTime?,
    onlyMapped: onlyMapped ?? this.onlyMapped,
    userLat: identical(userLat, _unset)
        ? this.userLat
        : (userLat as num?)?.toDouble(),
    userLng: identical(userLng, _unset)
        ? this.userLng
        : (userLng as num?)?.toDouble(),
    sort: sort ?? this.sort,
    limit: limit ?? this.limit,
    offset: offset ?? this.offset,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventFeedQuery &&
          other.search == search &&
          listEquals(other.categoryIds, categoryIds) &&
          listEquals(other.campusIds, campusIds) &&
          listEquals(other.majorIds, majorIds) &&
          other.from == from &&
          other.to == to &&
          other.onlyMapped == onlyMapped &&
          other.userLat == userLat &&
          other.userLng == userLng &&
          other.sort == sort &&
          other.limit == limit &&
          other.offset == offset;

  @override
  int get hashCode => Object.hash(
    search,
    Object.hashAll(categoryIds),
    Object.hashAll(campusIds),
    Object.hashAll(majorIds),
    from,
    to,
    onlyMapped,
    userLat,
    userLng,
    sort,
    limit,
    offset,
  );
}
