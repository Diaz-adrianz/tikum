import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tikum/features/static_data/data/static_data_repository.dart';
import 'package:tikum/features/static_data/domain/campus.dart';
import 'package:tikum/features/static_data/domain/static_data.dart';

final staticDataProvider = FutureProvider<StaticData>(
  (ref) => ref.watch(staticDataRepositoryProvider).fetchAll(),
);

final campusScopeProvider = NotifierProvider<CampusScope, int?>(
  CampusScope.new,
);

class CampusScope extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? campusId) => state = campusId;

  void ensureInitialized(int? campusId) {
    if (state == null) {
      state = campusId;
    }
  }
}

final selectedCampusProvider = Provider<Campus?>((ref) {
  final campusId = ref.watch(campusScopeProvider);
  final data = ref.watch(staticDataProvider).value;
  return data?.campusById(campusId);
});
