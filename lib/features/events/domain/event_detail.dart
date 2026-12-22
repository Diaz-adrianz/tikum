import 'package:tikum/features/events/domain/event.dart';
import 'package:tikum/features/guests/domain/guest.dart';

class EventDetail {
  EventDetail({
    required this.event,
    required this.guestCount,
    required List<int> majorIds,
    this.myGuest,
  }) : majorIds = List.unmodifiable(majorIds);

  final Event event;
  final int guestCount;
  final List<int> majorIds;
  final Guest? myGuest;
}
