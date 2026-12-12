import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tikum/core/strings.dart';

class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

String errorMessage(Object error) {
  if (kDebugMode) {
    print(error);
  }

  if (error is AppException) {
    return error.message;
  }
  if (error is PostgrestException) {
    if (error.code == '23505') {
      return S.studentNumberTaken;
    }
    final message = error.message;
    for (final entry in _databaseMessages.entries) {
      if (message.contains(entry.key)) {
        return entry.value;
      }
    }
    return S.genericError;
  }
  if (error is AuthException) {
    return S.authError;
  }
  if (error is StorageException) {
    return S.storageError;
  }
  if (error is SocketException || error is TimeoutException) {
    return S.networkError;
  }
  return S.genericError;
}

const _databaseMessages = <String, String>{
  'Event cancelled': 'Acara sudah dibatalkan.',
  'Event ended': 'Acara sudah berakhir.',
  'Registration closed': 'Pendaftaran sudah ditutup.',
  'Event full': 'Acara sudah penuh.',
  'Form consent required': 'Kamu harus mengisi formulir terlebih dahulu.',
  'Event not found': 'Acara tidak ditemukan.',
};
