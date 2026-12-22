import 'package:latlong2/latlong.dart';
import 'package:tikum/features/events/domain/event_summary.dart';

class MarkerGroup {
  const MarkerGroup({
    required this.key,
    required this.latitude,
    required this.longitude,
    required this.events,
  });

  final String key;
  final double latitude;
  final double longitude;
  final List<EventSummary> events;

  EventSummary get top => events.first;
  bool get isStack => events.length > 1;
  int get othersCount => events.length - 1;
  LatLng get point => LatLng(latitude, longitude);
}

List<MarkerGroup> groupEventMarkers(Iterable<EventSummary> events) {
  final grouped = <String, List<EventSummary>>{};

  for (final event in events) {
    final latitude = event.latitude;
    final longitude = event.longitude;
    if (latitude == null || longitude == null) {
      continue;
    }
    final key =
        '${latitude.toStringAsFixed(5)},${longitude.toStringAsFixed(5)}';
    (grouped[key] ??= []).add(event);
  }

  return [
    for (final entry in grouped.entries)
      if (entry.value.isNotEmpty) _group(entry.key, entry.value),
  ];
}

MarkerGroup _group(String key, List<EventSummary> events) {
  events.sort((a, b) {
    final byGuests = b.guestCount.compareTo(a.guestCount);
    if (byGuests != 0) {
      return byGuests;
    }
    return a.startAt.compareTo(b.startAt);
  });

  final top = events.first;
  return MarkerGroup(
    key: key,
    latitude: top.latitude!,
    longitude: top.longitude!,
    events: List.unmodifiable(events),
  );
}
