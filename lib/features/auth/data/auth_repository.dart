import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tikum/core/config/env.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/errors.dart';

class AuthRepository {
  AuthRepository(this._client, this._googleSignIn);

  final SupabaseClient _client;
  final GoogleSignIn _googleSignIn;
  Future<void>? _initialization;

  Future<void> signInWithGoogle() async {
    try {
      await _ensureInitialized();
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AppException(S.loginError);
      }
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const AppException(S.loginError);
      }
      throw AppException(errorMessage(error));
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Supabase sign-out still has to succeed if Google is already gone.
    }
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw AppException(errorMessage(error));
    }
  }

  Future<void> _ensureInitialized() async {
    _initialization ??= _googleSignIn.initialize(
      clientId: AppEnv.googleIosClientId.isEmpty
          ? null
          : AppEnv.googleIosClientId,
      serverClientId: AppEnv.googleWebClientId,
    );
    try {
      await _initialization;
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }
}
