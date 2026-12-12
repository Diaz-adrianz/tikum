import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:tikum/app/widgets/app_header.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/features/profile/providers/profile_providers.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

/// The shell hosting the four root destinations.
class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider).value;
    if (profile != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) {
          return;
        }
        ref
            .read(campusScopeProvider.notifier)
            .ensureInitialized(profile.campusId);
      });
    }

    return FScaffold(
      header: const AppHeader(),
      footer: FBottomNavigationBar(
        index: navigationShell.currentIndex,
        onChange: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        style: FBottomNavigationBarStyleDelta.delta(
          decoration: DecorationDelta.value(
            BoxDecoration(color: context.theme.colors.background),
          ),
        ),
        children: [
          FBottomNavigationBarItem(
            icon: context.theme.icons.calendar(context),
            label: const Text(S.navCalendar),
          ),
          FBottomNavigationBarItem(
            icon: const Icon(FLucideIcons.map),
            label: const Text(S.navMap),
          ),
          FBottomNavigationBarItem(
            icon: context.theme.icons.search(context),
            label: const Text(S.navExplore),
          ),
          FBottomNavigationBarItem(
            icon: context.theme.icons.userRound(context),
            label: const Text(S.navProfile),
          ),
        ],
      ),
      scaffoldStyle: FScaffoldStyleDelta.delta(
        footerDecoration: DecorationDelta.value(const BoxDecoration()),
      ),
      childPad: false,
      child: navigationShell,
    );
  }
}
