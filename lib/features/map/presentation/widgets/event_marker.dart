import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/features/events/domain/event_summary.dart';

class EventMarker extends StatelessWidget {
  const EventMarker({
    required this.event,
    required this.onPress,
    this.otherCount = 0,
    super.key,
  });

  final EventSummary event;
  final VoidCallback onPress;
  final int otherCount;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final isStack = otherCount > 0;
    final label = isStack ? S.moreEvents(event.title, otherCount) : event.title;

    return FTappable(
      onPress: onPress,
      semanticsLabel: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colors.card,
          borderRadius: theme.style.borderRadius.md,
          border: Border.all(color: theme.colors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: theme.style.borderRadius.sm,
                child: SizedBox.square(
                  dimension: 28,
                  child: _Thumbnail(url: event.posterUrl),
                ),
              ),
              const SizedBox(width: 6),
              if (isStack) ...[
                Icon(
                  FLucideIcons.layers,
                  size: 14,
                  color: theme.colors.primary,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.xs.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final image = url == null
        ? Image.asset('assets/images/placeholder.png', fit: BoxFit.cover)
        : CachedNetworkImage(
            imageUrl: url!,
            fit: BoxFit.cover,
            placeholder: (_, _) =>
                Image.asset('assets/images/placeholder.png', fit: BoxFit.cover),
            errorWidget: (_, _, _) =>
                Image.asset('assets/images/placeholder.png', fit: BoxFit.cover),
          );

    return image;
  }
}
