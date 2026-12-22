import 'package:tikum/core/strings.dart';

enum OccupancyLevel { full, almostFull, normal }

({int guests, int? capacity, OccupancyLevel level, String label}) occupancyOf(
  int guests,
  int? capacity,
) {
  if (capacity == null) {
    return (
      guests: guests,
      capacity: null,
      level: OccupancyLevel.normal,
      label: S.joinedCount(guests),
    );
  }

  final OccupancyLevel level;
  if (guests >= capacity) {
    level = OccupancyLevel.full;
  } else if (guests >= 0.8 * capacity) {
    level = OccupancyLevel.almostFull;
  } else {
    level = OccupancyLevel.normal;
  }
  return (
    guests: guests,
    capacity: capacity,
    level: level,
    label: S.occupancy(guests, capacity),
  );
}
