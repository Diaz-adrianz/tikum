import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:tikum/app/router.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/features/auth/providers/auth_providers.dart';
import 'package:tikum/features/profile/providers/profile_providers.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

final splashReadyProvider = FutureProvider<void>((ref) async {
  await Future.wait([
    Future<void>.delayed(const Duration(seconds: 2)),
    ref.watch(staticDataProvider.future),
    if (ref.watch(currentUserProvider) != null)
      ref.watch(myProfileProvider.future),
  ]);
});

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(splashReadyProvider);
    if (ready.hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.go(AppRoutes.home);
        }
      });
    }

    return FScaffold(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/logo.png', width: 120),
              const SizedBox(height: 24),
              Text(S.appName, style: context.theme.typography.display.xl2),
              const SizedBox(height: 8),
              Text(
                S.tagline,
                textAlign: TextAlign.center,
                style: context.theme.typography.body.sm.copyWith(
                  color: context.theme.colors.mutedForeground,
                ),
              ),
              const SizedBox(height: 32),
              if (ready.hasError) ...[
                Text(
                  errorMessage(ready.error!),
                  textAlign: TextAlign.center,
                  style: context.theme.typography.body.sm.copyWith(
                    color: context.theme.colors.destructive,
                  ),
                ),
                const SizedBox(height: 16),
                FButton(
                  onPress: () => ref.invalidate(splashReadyProvider),
                  child: Text(S.retry),
                ),
              ] else
                const FCircularProgress(),
            ],
          ),
        ),
      ),
    );
  }
}
