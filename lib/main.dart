import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tikum/core/theme/theme.dart';

Future<void> main() async {
  await Supabase.initialize(
    url: 'https://zftydeywrznzvidzmbwm.supabase.co',
    publishableKey: 'sb_publishable_LNeNY__Ovura0AC_pjor9w_B2xlCJn8',
  );
  runApp(Application());
}

class Application extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    supportedLocales: FLocalizations.supportedLocales,
    localizationsDelegates: const [...FLocalizations.localizationsDelegates],
    theme: lightTheme.toApproximateMaterialTheme(),
    darkTheme: darkTheme.toApproximateMaterialTheme(),
    builder: (context, child) => FTheme(
      data: Theme.brightnessOf(context) == .light ? lightTheme : darkTheme,
      child: FToaster(child: FTooltipGroup(child: child!)),
    ),
    // TODO: Add your router configuration here.
  );
}
