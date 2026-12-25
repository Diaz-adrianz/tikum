import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/datetime.dart';
import 'package:tikum/features/guests/domain/guest.dart';

class GuestCard extends StatelessWidget {
  const GuestCard({required this.guest, this.onTap, this.onKick, super.key});

  final Guest guest;
  final VoidCallback? onTap;
  final VoidCallback? onKick;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final name = guest.fullName ?? S.guestFallback;

    final card = FCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GuestAvatar(avatarUrl: guest.avatarUrl, name: guest.fullName),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: theme.typography.body.md.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (guest.message case final message?) ...[
                    const SizedBox(height: 4),
                    Text(message, style: theme.typography.body.sm),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    timeago.format(toJakarta(guest.joinedAt), locale: 'id'),
                    style: theme.typography.body.xs.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            if (onKick != null)
              FButton.icon(
                variant: .destructive,
                size: .sm,
                semanticsLabel: S.kickGuest,
                onPress: onKick,
                child: const Icon(FLucideIcons.x),
              ),
          ],
        ),
      ),
    );

    if (onTap == null) {
      return card;
    }
    return FTappable(onPress: onTap, child: card);
  }
}

class _GuestAvatar extends StatelessWidget {
  const _GuestAvatar({required this.avatarUrl, required this.name});

  final String? avatarUrl;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);
    final fallback = initials == null
        ? context.theme.icons.userRound(context)
        : Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(child: Text(initials)),
          );

    final url = avatarUrl;
    if (url == null) {
      return FAvatar.raw(size: 40, child: fallback);
    }
    return FAvatar(
      size: 40,
      image: NetworkImage(url),
      fallback: fallback,
      semanticsLabel: name,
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
