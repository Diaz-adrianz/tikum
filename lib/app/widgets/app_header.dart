import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:tikum/app/router.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/features/profile/providers/profile_providers.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

/// The persistent header shared by every destination in [AppShell].
class AppHeader extends ConsumerWidget {
  const AppHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider).value;

    return FHeader(
      title: const _CampusSelector(),
      suffixes: [
        _Avatar(avatarUrl: profile?.avatarUrl, fullName: profile?.fullName),
      ],
    );
  }
}

class _CampusSelector extends ConsumerWidget {
  const _CampusSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campuses = ref.watch(staticDataProvider).value?.campuses;
    final selected = ref.watch(selectedCampusProvider);
    final label = selected == null
        ? S.chooseCampus
        : (selected.shortName ?? selected.name);

    if (campuses == null || campuses.isEmpty) {
      return Text(label, overflow: TextOverflow.ellipsis);
    }

    return FPopoverMenu(
      maxHeight: 320,
      menuBuilder: (context, controller, _) => [
        FItemGroup.group(
          children: [
            for (final campus in campuses)
              FItem(
                title: Text(campus.name),
                selected: campus.id == selected?.id,
                semanticsChecked: campus.id == selected?.id,
                onPress: () {
                  ref.read(campusScopeProvider.notifier).select(campus.id);
                  controller.hide();
                },
              ),
          ],
        ),
      ],
      builder: (context, controller, _) => FTappable(
        semanticsLabel: S.chooseCampus,
        onPress: controller.toggle,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 4),
            context.theme.icons.chevronDown(context),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.avatarUrl, required this.fullName});

  final String? avatarUrl;
  final String? fullName;

  @override
  Widget build(BuildContext context) {
    final url = avatarUrl;

    return FTappable(
      semanticsLabel: S.profile,
      onPress: () => context.go(AppRoutes.profile),
      child: FAvatar.raw(
        size: 36,
        child: url != null
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, _, _) => _Initials(name: fullName),
              )
            : _Initials(name: fullName),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);
    if (initials == null) {
      return context.theme.icons.userRound(context);
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: FittedBox(child: Text(initials)),
    );
  }
}

String? _initials(String? name) {
  final words = name
      ?.trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words == null || words.isEmpty) {
    return null;
  }
  final first = words.first.characters.first;
  final last = words.length > 1 ? words.last.characters.first : '';
  return '$first$last'.toUpperCase();
}
