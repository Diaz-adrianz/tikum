import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart';
import 'package:tikum/core/utils/datetime.dart';

class DayStrip extends StatelessWidget {
  const DayStrip({
    required this.selectedDay,
    required this.onSelected,
    super.key,
  });

  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final today = jakartaToday();

    return SizedBox(
      height: 72,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemBuilder: (context, index) {
          final day = today.add(Duration(days: index));
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _DayCell(
              day: day,
              selected: _sameDate(day, selectedDay),
              onPress: () => onSelected(day),
            ),
          );
        },
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.onPress,
  });

  final DateTime day;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final weekdayStyle = theme.typography.body.xs.copyWith(
      color: selected ? colors.primaryForeground : colors.mutedForeground,
    );
    final numberStyle = theme.typography.body.md.copyWith(
      color: selected ? colors.primaryForeground : colors.foreground,
      fontWeight: FontWeight.w600,
    );

    return FTappable(
      onPress: onPress,
      child: Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.secondary,
          borderRadius: theme.style.borderRadius.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(DateFormat('EEE', 'id_ID').format(day), style: weekdayStyle),
            const SizedBox(height: 2),
            Text('${day.day}', style: numberStyle),
          ],
        ),
      ),
    );
  }
}

bool _sameDate(DateTime a, DateTime b) {
  final localA = toJakarta(a);
  final localB = toJakarta(b);
  return localA.year == localB.year &&
      localA.month == localB.month &&
      localA.day == localB.day;
}
