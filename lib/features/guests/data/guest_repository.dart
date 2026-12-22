import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tikum/core/supabase/supabase_provider.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/features/guests/domain/guest.dart';
import 'package:tikum/features/guests/domain/guest_details.dart';

class GuestRepository {
  GuestRepository(this._client);

  final SupabaseClient _client;

  Future<List<Guest>> fetchGuests(String eventId) async {
    try {
      final rows = await _client
          .from('guests')
          .select(
            'user_id, message, joined_at, profiles(full_name, avatar_url)',
          )
          .eq('event_id', eventId)
          .order('joined_at');
      return [for (final row in rows) Guest.fromJson(row)];
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<Guest?> fetchMyGuest(String eventId, String userId) async {
    try {
      final row = await _client
          .from('guests')
          .select(
            'user_id, message, joined_at, profiles(full_name, avatar_url)',
          )
          .eq('event_id', eventId)
          .eq('user_id', userId)
          .maybeSingle();
      return row == null ? null : Guest.fromJson(row);
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> join({
    required String eventId,
    required String userId,
    String? message,
    required bool formCompleted,
  }) async {
    try {
      await _client.from('guests').insert({
        'event_id': eventId,
        'user_id': userId,
        'message': message,
        'form_completed': formCompleted,
      });
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> leave({required String eventId, required String userId}) async {
    try {
      await _client
          .from('guests')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', userId);
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> kick({required String eventId, required String userId}) async {
    try {
      await _client
          .from('guests')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', userId);
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<List<GuestDetails>> fetchGuestDetails(String eventId) async {
    try {
      final response = await _client.rpc(
        'event_guest_list',
        params: {'p_event_id': eventId},
      );
      final rows = response as List<dynamic>;
      return [
        for (final row in rows)
          GuestDetails.fromJson(row as Map<String, dynamic>),
      ];
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }
}

final guestRepositoryProvider = Provider<GuestRepository>(
  (ref) => GuestRepository(ref.watch(supabaseProvider)),
);
