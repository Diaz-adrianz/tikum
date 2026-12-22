import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/theme/theme.dart';
import 'package:tikum/features/events/domain/event_occupancy.dart';

class OccupancyBadge extends StatelessWidget {
  const OccupancyBadge({
    required this.guests,
    required this.capacity,
    super.key,
  });

  final int guests;
  final int? capacity;

  @override
  Widget build(BuildContext context) {
    final capacity = this.capacity;
    if (capacity == null) {
      return const SizedBox.shrink();
    }

    final theme = context.theme;
    final occupancy = occupancyOf(guests, capacity);

    return switch (occupancy.level) {
      OccupancyLevel.full => FBadge(
        variant: FBadgeVariant.destructive,
        child: Text(occupancy.label),
      ),
      OccupancyLevel.almostFull => FBadge(
        variant: FBadgeVariant.secondary,
        style: .delta(
          decoration: DecorationDelta.shapeDelta(
            color: theme.colors.app.warning,
          ),
          labelTextStyle: .delta(color: theme.colors.foreground),
        ),
        child: Text(occupancy.label),
      ),
      OccupancyLevel.normal => FBadge(
        variant: FBadgeVariant.secondary,
        child: Text(occupancy.label),
      ),
    };
  }
}
