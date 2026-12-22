import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:tikum/app/router.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/datetime.dart';
import 'package:tikum/core/widgets/async_view.dart';
import 'package:tikum/features/calendar/presentation/widgets/day_strip.dart';
import 'package:tikum/features/events/domain/event_feed_query.dart';
import 'package:tikum/features/events/domain/event_filters.dart';
import 'package:tikum/features/events/domain/event_summary.dart';
import 'package:tikum/features/events/domain/feed_sort.dart';
import 'package:tikum/features/events/presentation/widgets/event_card.dart';
import 'package:tikum/features/events/presentation/widgets/event_filter_sheet.dart';
import 'package:tikum/features/events/providers/event_providers.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _selectedDay;
  late EventFilters _filters;
  FeedSort _sort = FeedSort.distance;

  @override
  void initState() {
    super.initState();
    _selectedDay = jakartaToday();
    final scope = ref.read(campusScopeProvider);
    _filters = EventFilters(campusIds: scope == null ? const [] : [scope]);
  }

  Future<void> _openFilters() async {
    final data = ref.read(staticDataProvider).value;
    if (data == null) {
      return;
    }
    final result = await showEventFilterSheet(
      context,
      initial: _filters,
      categories: data.categories,
      campuses: data.campuses,
      majors: data.majors,
    );
    if (result != null && mounted) {
      setState(() => _filters = result);
    }
  }

  void _clearFilters() => setState(() => _filters = EventFilters());

  @override
  Widget build(BuildContext context) {
    ref.listen<int?>(campusScopeProvider, (_, next) {
      final campusIds = next == null ? const <int>[] : [next];
      if (listEquals(_filters.campusIds, campusIds)) {
        return;
      }
      setState(() => _filters = _filters.copyWith(campusIds: campusIds));
    });

    final staticData = ref.watch(staticDataProvider).value;
    final range = dayRangeJakarta(_selectedDay);
    final query = EventFeedQuery(
      categoryIds: _filters.categoryIds,
      campusIds: _filters.campusIds,
      majorIds: _filters.majorIds,
      from: range.from,
      to: range.to,
      sort: _sort,
      limit: 100,
      offset: 0,
    );
    final events = ref.watch(eventsFeedProvider(query));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DayStrip(
          selectedDay: _selectedDay,
          onSelected: (day) => setState(() => _selectedDay = day),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FSelect<FeedSort>(
                  control: FSelectControl.lifted(
                    value: _sort,
                    onChange: (value) {
                      if (value != null) {
                        setState(() => _sort = value);
                      }
                    },
                  ),
                  items: const {
                    S.sortDistance: FeedSort.distance,
                    S.sortTime: FeedSort.time,
                    S.sortGuests: FeedSort.guests,
                  },
                  label: const Text(S.sort),
                  hint: S.sortDistance,
                ),
              ),
              const SizedBox(width: 8),
              FButton(
                variant: .outline,
                onPress: staticData == null ? null : _openFilters,
                child: const Text(S.filter),
              ),
            ],
          ),
        ),
        if (!_filters.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final id in _filters.categoryIds)
                  if (staticData?.categoryById(id)?.name case final name?)
                    _FilterChip(
                      label: name,
                      onRemove: () => setState(
                        () => _filters = _filters.copyWith(
                          categoryIds: _filters.categoryIds
                              .where((value) => value != id)
                              .toList(),
                        ),
                      ),
                    ),
                for (final id in _filters.campusIds)
                  if (staticData?.campusById(id)?.name case final name?)
                    _FilterChip(
                      label: name,
                      onRemove: () => setState(
                        () => _filters = _filters.copyWith(
                          campusIds: _filters.campusIds
                              .where((value) => value != id)
                              .toList(),
                        ),
                      ),
                    ),
                for (final id in _filters.majorIds)
                  if (staticData?.majorById(id)?.name case final name?)
                    _FilterChip(
                      label: name,
                      onRemove: () => setState(
                        () => _filters = _filters.copyWith(
                          majorIds: _filters.majorIds
                              .where((value) => value != id)
                              .toList(),
                        ),
                      ),
                    ),
                FButton(
                  variant: .ghost,
                  size: .sm,
                  onPress: _clearFilters,
                  child: const Text(S.clear),
                ),
              ],
            ),
          ),
        Expanded(
          child: AsyncView<List<EventSummary>>(
            value: events,
            emptyMessage: _filters.isEmpty ? S.noEventsDay : S.noEventsFiltered,
            onRetry: () => ref.invalidate(eventsFeedProvider(query)),
            builder: (context, items) => ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final event = items[index];
                return EventCard(
                  event: event,
                  onTap: () => context.push(AppRoutes.event(event.id)),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return FTappable(
      onPress: onRemove,
      semanticsLabel: label,
      child: FBadge(
        variant: FBadgeVariant.secondary,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(width: 4),
            IconTheme.merge(
              data: IconThemeData(
                size: 14,
                color: theme.colors.mutedForeground,
              ),
              child: theme.icons.x(context),
            ),
          ],
        ),
      ),
    );
  }
}
