import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:tikum/app/router.dart';
import 'package:tikum/core/theme/theme.dart';

class TikumApp extends ConsumerWidget {
  const TikumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    routerConfig: ref.watch(routerProvider),
    locale: const Locale('id', 'ID'),
    supportedLocales: FLocalizations.supportedLocales,
    localizationsDelegates: const [...FLocalizations.localizationsDelegates],
    theme: lightTheme.toApproximateMaterialTheme(),
    builder: (context, child) => FTheme(
      data: lightTheme,
      child: FToaster(child: FTooltipGroup(child: child!)),
    ),
  );
}
