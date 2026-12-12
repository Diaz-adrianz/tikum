import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/supabase/supabase_provider.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/features/profile/domain/profile.dart';

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<Profile> fetchMyProfile() async {
    try {
      final response = await _client.rpc('my_profile');
      return _parse(response);
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<Profile> updateProfile(ProfilePatch patch) async {
    try {
      await _client.from('profiles').update(patch.toJson()).eq('id', _userId());
      return await fetchMyProfile();
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<Profile> updateAvatar(String avatarUrl) async {
    try {
      await _client
          .from('profiles')
          .update({'avatar_url': avatarUrl})
          .eq('id', _userId());
      return await fetchMyProfile();
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Profile _parse(Object? response) {
    final json = switch (response) {
      [final Map<String, dynamic> row, ...] => row,
      final Map<String, dynamic> row => row,
      _ => throw const AppException(S.genericError),
    };
    return Profile.fromJson(json);
  }

  String _userId() {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const AppException(S.authError);
    }
    return id;
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseProvider)),
);
