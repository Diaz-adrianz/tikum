import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/features/profile/domain/profile.dart';
import 'package:tikum/features/static_data/domain/static_data.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.profile,
    required this.email,
    required this.staticData,
    required this.onEdit,
    required this.onSignOut,
    super.key,
  });

  final Profile profile;
  final String? email;
  final StaticData? staticData;
  final VoidCallback onEdit;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final mutedStyle = theme.typography.body.sm.copyWith(
      color: theme.colors.mutedForeground,
    );
    final name = profile.fullName ?? S.notFilled;
    final campus = staticData?.campusById(profile.campusId)?.name ?? S.noCampus;
    final major = staticData?.majorById(profile.majorId)?.name ?? S.noMajor;
    final faculty = profile.faculty ?? S.noFaculty;

    return FCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ProfileAvatar(
                  avatarUrl: profile.avatarUrl,
                  fullName: profile.fullName,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: theme.typography.display.sm),
                      const SizedBox(height: 4),
                      Text(
                        email ?? S.notFilled,
                        style: mutedStyle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                FPopoverMenu(
                  menuBuilder: (context, controller, _) => [
                    FItemGroup.group(
                      children: [
                        FItem(
                          prefix: const Icon(FLucideIcons.pencil),
                          title: const Text(S.editProfile),
                          onPress: () {
                            controller.hide();
                            onEdit();
                          },
                        ),
                        FItem(
                          variant: FItemVariant.destructive,
                          prefix: const Icon(FLucideIcons.logOut),
                          title: const Text(S.logout),
                          onPress: () {
                            controller.hide();
                            onSignOut();
                          },
                        ),
                      ],
                    ),
                  ],
                  builder: (context, controller, _) => FButton.icon(
                    variant: .ghost,
                    size: .sm,
                    onPress: controller.toggle,
                    semanticsLabel: S.profileMenu,
                    child: const Icon(FLucideIcons.ellipsis),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _InfoRow(
              label: S.studentNumber,
              value: profile.studentNumber ?? S.notFilled,
            ),
            _InfoRow(label: S.campus, value: campus),
            _InfoRow(label: S.major, value: major),
            _InfoRow(label: S.faculty, value: faculty),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: theme.typography.body.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.typography.body.sm.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.avatarUrl, required this.fullName});

  final String? avatarUrl;
  final String? fullName;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final url = avatarUrl;
    final initials = _initials(fullName);
    final fallback = initials == null
        ? Icon(
            FLucideIcons.userRound,
            size: 28,
            color: theme.colors.mutedForeground,
          )
        : Text(initials, style: theme.typography.display.sm);

    return FAvatar.raw(
      size: 64,
      child: url == null
          ? fallback
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              width: 64,
              height: 64,
              placeholder: (_, _) => fallback,
              errorWidget: (_, _, _) => fallback,
            ),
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
