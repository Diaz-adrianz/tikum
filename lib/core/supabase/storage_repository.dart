import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/supabase/supabase_provider.dart';
import 'package:tikum/core/utils/errors.dart';

class StorageRepository {
  StorageRepository(this._client);

  final SupabaseClient _client;

  Future<String> uploadAvatar(Uint8List bytes) =>
      _upload(bucket: 'avatars', path: '${_userId()}/avatar.jpg', bytes: bytes);

  Future<String> uploadPoster({
    required String eventId,
    required Uint8List bytes,
  }) => _upload(
    bucket: 'posters',
    path: '${_userId()}/$eventId.jpg',
    bytes: bytes,
  );

  Future<String> _upload({
    required String bucket,
    required String path,
    required Uint8List bytes,
  }) async {
    try {
      await _client.storage
          .from(bucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );
      final url = _client.storage.from(bucket).getPublicUrl(path);
      final separator = url.contains('?') ? '&' : '?';
      return '$url${separator}v=${DateTime.now().millisecondsSinceEpoch}';
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  String _userId() {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const AppException(S.authError);
    }
    return id;
  }
}

final storageRepositoryProvider = Provider<StorageRepository>(
  (ref) => StorageRepository(ref.watch(supabaseProvider)),
);
