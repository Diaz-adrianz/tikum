import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/datetime.dart';
import 'package:tikum/core/utils/distance.dart';
import 'package:tikum/features/events/domain/event_summary.dart';

class EventCard extends StatelessWidget {
  const EventCard({
    required this.event,
    this.onTap,
    this.showCancelled = false,
    super.key,
  });

  final EventSummary event;
  final VoidCallback? onTap;
  final bool showCancelled;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final mutedStyle = theme.typography.body.sm.copyWith(
      color: theme.colors.mutedForeground,
    );
    final distance = formatDistanceKm(event.distanceKm);

    final card = FCard(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: event.posterUrl == null
                ? Image.asset(
                    'assets/images/placeholder.png',
                    fit: BoxFit.cover,
                  )
                : CachedNetworkImage(
                    imageUrl: event.posterUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => Image.asset(
                      'assets/images/placeholder.png',
                      fit: BoxFit.cover,
                    ),
                    errorWidget: (_, _, _) => Image.asset(
                      'assets/images/placeholder.png',
                      fit: BoxFit.cover,
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: theme.typography.body.lg.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (showCancelled && event.isCancelled) ...[
                      const SizedBox(width: 8),
                      FBadge(
                        variant: FBadgeVariant.destructive,
                        child: const Text(S.eventCancelled),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                _MetaRow(
                  icon: theme.icons.calendar(context),
                  text: formatCardDate(event.startAt),
                  style: mutedStyle,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _MetaRow(
                        icon: const Icon(FLucideIcons.users),
                        text: S.joinedCount(event.guestCount),
                        style: mutedStyle,
                      ),
                    ),
                    if (distance != null)
                      _MetaRow(
                        icon: const Icon(FLucideIcons.mapPin),
                        text: distance,
                        style: mutedStyle,
                      ),
                  ],
                ),
                if (event.hostAlias case final host?) ...[
                  const SizedBox(height: 6),
                  _MetaRow(
                    icon: const Icon(FLucideIcons.userRound),
                    text: host,
                    style: mutedStyle,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return card;
    }
    return FTappable(onPress: onTap, child: card);
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text, required this.style});

  final Widget icon;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconTheme.merge(
        data: IconThemeData(size: style.fontSize, color: style.color),
        child: icon,
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(text, style: style, overflow: TextOverflow.ellipsis),
      ),
    ],
  );
}
