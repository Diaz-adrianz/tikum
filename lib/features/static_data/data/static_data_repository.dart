import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tikum/core/supabase/supabase_provider.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/features/static_data/domain/campus.dart';
import 'package:tikum/features/static_data/domain/category.dart';
import 'package:tikum/features/static_data/domain/major.dart';
import 'package:tikum/features/static_data/domain/static_data.dart';

class StaticDataRepository {
  StaticDataRepository(this._client);

  final SupabaseClient _client;

  Future<StaticData> fetchAll() async {
    try {
      final results = await Future.wait([
        _client
            .from('campuses')
            .select('id, name, short_name, city, latitude, longitude')
            .order('name'),
        _client.from('majors').select('id, name').order('name'),
        _client.from('categories').select('id, name, slug, icon').order('name'),
      ]);
      return StaticData(
        campuses: _rows(results[0], Campus.fromJson),
        majors: _rows(results[1], Major.fromJson),
        categories: _rows(results[2], Category.fromJson),
      );
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  List<T> _rows<T>(
    List<dynamic> rows,
    T Function(Map<String, dynamic>) parse,
  ) => [for (final row in rows) parse(row as Map<String, dynamic>)];
}

final staticDataRepositoryProvider = Provider<StaticDataRepository>(
  (ref) => StaticDataRepository(ref.watch(supabaseProvider)),
);
