import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:tikum/core/location/location_repository.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => LocationRepository(),
);

final userLocationProvider = FutureProvider<Position?>((ref) {
  return ref.watch(locationRepositoryProvider).currentPosition();
});

final originLatLngProvider = FutureProvider<LatLng?>((ref) async {
  final campus = ref.watch(selectedCampusProvider);
  final position = await ref.watch(userLocationProvider.future);

  if (position != null) {
    return LatLng(position.latitude, position.longitude);
  }
  if (campus != null && campus.hasCoordinates) {
    return LatLng(campus.latitude!, campus.longitude!);
  }
  return null;
});
