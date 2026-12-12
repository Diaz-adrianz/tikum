import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tikum/core/supabase/storage_repository.dart';
import 'package:tikum/features/auth/providers/auth_providers.dart';
import 'package:tikum/features/profile/data/profile_repository.dart';
import 'package:tikum/features/profile/domain/profile.dart';

final myProfileProvider = AsyncNotifierProvider<MyProfileController, Profile?>(
  MyProfileController.new,
);

class MyProfileController extends AsyncNotifier<Profile?> {
  @override
  Future<Profile?> build() async {
    if (ref.watch(currentUserProvider) == null) {
      return null;
    }
    return ref.watch(profileRepositoryProvider).fetchMyProfile();
  }

  Future<void> refresh() async {
    if (ref.read(currentUserProvider) == null) {
      state = const AsyncData(null);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).fetchMyProfile(),
    );
  }

  Future<void> save(ProfilePatch patch) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).updateProfile(patch),
    );
  }

  Future<void> uploadAvatar(Uint8List bytes) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final url = await ref.read(storageRepositoryProvider).uploadAvatar(bytes);
      return ref.read(profileRepositoryProvider).updateAvatar(url);
    });
  }
}
