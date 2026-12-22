import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tikum/features/guests/data/guest_repository.dart';
import 'package:tikum/features/guests/domain/guest.dart';
import 'package:tikum/features/guests/domain/guest_details.dart';

final eventGuestsProvider = FutureProvider.autoDispose
    .family<List<Guest>, String>(
      (ref, eventId) => ref.watch(guestRepositoryProvider).fetchGuests(eventId),
    );

final guestDetailsProvider = FutureProvider.autoDispose
    .family<List<GuestDetails>, String>(
      (ref, eventId) =>
          ref.watch(guestRepositoryProvider).fetchGuestDetails(eventId),
    );
