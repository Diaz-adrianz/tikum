import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tikum/core/location/location_providers.dart';
import 'package:tikum/features/auth/providers/auth_providers.dart';
import 'package:tikum/features/events/data/event_repository.dart';
import 'package:tikum/features/events/domain/event_detail.dart';
import 'package:tikum/features/events/domain/event_feed_query.dart';
import 'package:tikum/features/events/domain/event_summary.dart';
import 'package:tikum/features/events/domain/feed_sort.dart';

final eventsFeedProvider = FutureProvider.autoDispose
    .family<List<EventSummary>, EventFeedQuery>((ref, query) async {
      var effective = query;
      if (query.sort == FeedSort.distance) {
        final origin = await ref.watch(originLatLngProvider.future);
        effective = query.copyWith(
          userLat: origin?.latitude,
          userLng: origin?.longitude,
        );
      }
      return ref.watch(eventRepositoryProvider).fetchFeed(effective);
    });

final eventDetailProvider = FutureProvider.autoDispose
    .family<EventDetail, String>(
      (ref, eventId) => ref.watch(eventRepositoryProvider).fetchDetail(eventId),
    );

final hostedEventsProvider = FutureProvider.autoDispose<List<EventSummary>>((
  ref,
) async {
  final userId = ref.watch(currentUserProvider)?.id;
  if (userId == null) {
    return const [];
  }
  return ref.watch(eventRepositoryProvider).fetchHostedEvents(userId);
});

final joinedEventsProvider = FutureProvider.autoDispose<List<EventSummary>>((
  ref,
) async {
  final userId = ref.watch(currentUserProvider)?.id;
  if (userId == null) {
    return const [];
  }
  return ref.watch(eventRepositoryProvider).fetchJoinedEvents(userId);
});
