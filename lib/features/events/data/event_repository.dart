import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tikum/core/supabase/supabase_provider.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/features/events/domain/event.dart';
import 'package:tikum/features/events/domain/event_detail.dart';
import 'package:tikum/features/events/domain/event_draft.dart';
import 'package:tikum/features/events/domain/event_feed_query.dart';
import 'package:tikum/features/events/domain/event_summary.dart';
import 'package:tikum/features/guests/data/guest_repository.dart';

const _eventColumns =
    'id, creator_id, host_alias, category_id, campus_id, title, description, '
    'poster_url, form_url, requires_form, location_name, location_detail, '
    'latitude, longitude, map_place_id, start_at, end_at, '
    'registration_deadline, capacity, status';

class EventRepository {
  EventRepository(this._client, this._guests);

  final SupabaseClient _client;
  final GuestRepository _guests;

  Future<List<EventSummary>> fetchFeed(EventFeedQuery query) async {
    try {
      final response = await _client.rpc(
        'events_feed',
        params: {
          'p_search': query.search.trim().isEmpty ? null : query.search,
          'p_category_ids': query.categoryIds.isEmpty
              ? null
              : query.categoryIds,
          'p_campus_ids': query.campusIds.isEmpty ? null : query.campusIds,
          'p_major_ids': query.majorIds.isEmpty ? null : query.majorIds,
          'p_from': query.from?.toUtc().toIso8601String(),
          'p_to': query.to?.toUtc().toIso8601String(),
          'p_only_mapped': query.onlyMapped,
          'p_user_lat': query.userLat,
          'p_user_lng': query.userLng,
          'p_sort': query.sort.wire,
          'p_limit': query.limit,
          'p_offset': query.offset,
        },
      );
      final rows = response as List<dynamic>;
      return [
        for (final row in rows)
          EventSummary.fromFeedJson(row as Map<String, dynamic>),
      ];
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<EventDetail> fetchDetail(String eventId) async {
    try {
      final row = await _client
          .from('events')
          .select('*, guests(count), event_majors(major_id)')
          .eq('id', eventId)
          .single();
      final event = Event.fromJson(row);
      final userId = _client.auth.currentUser?.id;
      final myGuest = userId == null
          ? null
          : await _guests.fetchMyGuest(eventId, userId);
      return EventDetail(
        event: event,
        guestCount: _countFrom(row['guests']),
        majorIds: _majorIdsFrom(row['event_majors']),
        myGuest: myGuest,
      );
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<List<EventSummary>> fetchHostedEvents(String userId) async {
    try {
      final rows = await _client
          .from('events')
          .select('$_eventColumns, guests(count)')
          .eq('creator_id', userId)
          .order('start_at', ascending: false);
      return [for (final row in rows) EventSummary.fromEventRow(row)];
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<List<EventSummary>> fetchJoinedEvents(String userId) async {
    try {
      final guestRows = await _client
          .from('guests')
          .select('event_id')
          .eq('user_id', userId);
      final eventIds = [for (final row in guestRows) row['event_id'] as String];
      if (eventIds.isEmpty) {
        return const [];
      }

      final rows = await _client
          .from('events')
          .select('$_eventColumns, guests(count)')
          .inFilter('id', eventIds)
          .order('start_at', ascending: false);
      return [
        for (final row in rows)
          if (row['status'] != 'cancelled')
            EventSummary.fromEventRow(row, isJoined: true),
      ];
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<String> create(EventDraft draft) async {
    try {
      final row = await _client
          .from('events')
          .insert(draft.toJson())
          .select('id')
          .single();
      return row['id'] as String;
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> update(String eventId, EventDraft draft) async {
    try {
      await _client.from('events').update(draft.toJson()).eq('id', eventId);
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> replaceMajors(String eventId, List<int> majorIds) async {
    try {
      await _client.from('event_majors').delete().eq('event_id', eventId);
      if (majorIds.isEmpty) {
        return;
      }
      await _client.from('event_majors').insert([
        for (final majorId in majorIds.toSet())
          {'event_id': eventId, 'major_id': majorId},
      ]);
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> setPoster(String eventId, String posterUrl) async {
    try {
      await _client
          .from('events')
          .update({'poster_url': posterUrl})
          .eq('id', eventId);
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> delete(String eventId) async {
    try {
      await _client.from('events').delete().eq('id', eventId);
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }
}

int _countFrom(Object? value) {
  if (value is List && value.isNotEmpty && value.first is Map) {
    final count = (value.first as Map)['count'];
    return count is num ? count.toInt() : 0;
  }
  return 0;
}

List<int> _majorIdsFrom(Object? value) {
  if (value is! List) {
    return const [];
  }
  return [
    for (final entry in value)
      if (entry is Map && entry['major_id'] is num)
        (entry['major_id'] as num).toInt(),
  ];
}

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => EventRepository(
    ref.watch(supabaseProvider),
    ref.watch(guestRepositoryProvider),
  ),
);
