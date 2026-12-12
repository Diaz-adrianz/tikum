import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:timezone/data/latest.dart' as tz;
import 'package:tikum/app/app.dart';
import 'package:tikum/core/config/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  Intl.defaultLocale = 'id_ID';
  await initializeDateFormatting('id_ID');
  timeago.setLocaleMessages('id', timeago.IdMessages());

  assert(AppEnv.supabaseUrl.isNotEmpty, 'SUPABASE_URL is missing');
  assert(
    AppEnv.supabasePublishableKey.isNotEmpty,
    'SUPABASE_PUBLISHABLE_KEY is missing',
  );
  assert(
    AppEnv.googleWebClientId.isNotEmpty,
    'GOOGLE_WEB_CLIENT_ID is missing',
  );

  await Supabase.initialize(
    url: AppEnv.supabaseUrl,
    publishableKey: AppEnv.supabasePublishableKey,
  );
  runApp(const ProviderScope(child: TikumApp()));
}
