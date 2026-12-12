import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/core/widgets/toast.dart';
import 'package:tikum/features/auth/providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _loading = false;

  Future<void> _signIn() async {
    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).signIn();
    } catch (error) {
      if (mounted) {
        showToast(context, errorMessage(error), error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => FScaffold(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', width: 120),
            const SizedBox(height: 24),
            Text(S.appName, style: context.theme.typography.display.xl2),
            const SizedBox(height: 8),
            Text(
              S.appDescription,
              textAlign: TextAlign.center,
              style: context.theme.typography.body.sm.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 32),
            FButton(
              onPress: _loading ? null : _signIn,
              prefix: _loading ? null : context.theme.icons.userRound(context),
              child: _loading ? const FCircularProgress() : Text(S.loginButton),
            ),
          ],
        ),
      ),
    ),
  );
}
