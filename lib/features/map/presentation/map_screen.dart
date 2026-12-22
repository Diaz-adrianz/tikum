import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:tikum/app/router.dart';
import 'package:tikum/core/location/location_providers.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/datetime.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/features/events/domain/event_feed_query.dart';
import 'package:tikum/features/events/domain/event_filters.dart';
import 'package:tikum/features/events/domain/event_summary.dart';
import 'package:tikum/features/events/domain/feed_sort.dart';
import 'package:tikum/features/events/presentation/widgets/event_card.dart';
import 'package:tikum/features/events/presentation/widgets/event_filter_sheet.dart';
import 'package:tikum/features/events/providers/event_providers.dart';
import 'package:tikum/features/map/presentation/widgets/event_marker.dart';
import 'package:tikum/features/map/presentation/widgets/marker_group.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

const _jakartaFallback = LatLng(-6.2, 106.816666);
const _mapZoom = 15.0;

enum _DateSpan { today, thisWeek, thisMonth, nextMonth }

String _spanLabel(_DateSpan span) => switch (span) {
  _DateSpan.today => S.today,
  _DateSpan.thisWeek => S.thisWeek,
  _DateSpan.thisMonth => S.thisMonth,
  _DateSpan.nextMonth => S.nextMonth,
};

({DateTime from, DateTime to}) _spanRange(_DateSpan span) {
  final today = jakartaToday();
  return switch (span) {
    _DateSpan.today => dayRangeJakarta(today),
    _DateSpan.thisWeek => weekRangeJakarta(today),
    _DateSpan.thisMonth => monthRangeJakarta(today),
    _DateSpan.nextMonth => monthRangeJakarta(today, monthOffset: 1),
  };
}

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();
  late EventFilters _filters;
  _DateSpan _span = _DateSpan.today;
  MapOptions? _options;
  bool _originHandled = false;

  @override
  void initState() {
    super.initState();
    final scope = ref.read(campusScopeProvider);
    _filters = EventFilters(campusIds: scope == null ? const [] : [scope]);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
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

  Future<void> _openStack(MarkerGroup group) async {
    await showFSheet<void>(
      context: context,
      side: FLayout.btt,
      useRootNavigator: true,
      mainAxisMaxRatio: 0.85,
      builder: (sheetContext) {
        final theme = sheetContext.theme;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colors.background,
            borderRadius: theme.style.borderRadius.lg,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          S.moreEvents(group.top.title, group.othersCount),
                          style: theme.typography.body.lg.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      FButton.icon(
                        variant: .ghost,
                        size: .sm,
                        onPress: () => Navigator.of(sheetContext).pop(),
                        child: theme.icons.x(sheetContext),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: group.events.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final event = group.events[index];
                      return EventCard(
                        event: event,
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          if (mounted) {
                            context.push(AppRoutes.event(event.id));
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  LatLng _fallbackCenter() {
    final campus = ref.read(selectedCampusProvider);
    if (campus != null && campus.hasCoordinates) {
      return LatLng(campus.latitude!, campus.longitude!);
    }
    return _jakartaFallback;
  }

  void _moveOnce(LatLng origin) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _mapController.move(origin, _mapZoom);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int?>(campusScopeProvider, (_, next) {
      final campusIds = next == null ? const <int>[] : [next];
      if (listEquals(_filters.campusIds, campusIds)) {
        return;
      }
      setState(() => _filters = _filters.copyWith(campusIds: campusIds));
    });

    final originState = ref.watch(originLatLngProvider);
    final origin = originState.value;

    if (_options == null) {
      _options = MapOptions(
        initialCenter: origin ?? _fallbackCenter(),
        initialZoom: _mapZoom,
        backgroundColor: context.theme.colors.background,
      );
      _originHandled = originState.hasValue;
    } else if (!_originHandled && originState.hasValue) {
      _originHandled = true;
      if (origin != null) {
        _moveOnce(origin);
      }
    }

    final range = _spanRange(_span);
    final query = EventFeedQuery(
      categoryIds: _filters.categoryIds,
      campusIds: _filters.campusIds,
      majorIds: _filters.majorIds,
      from: range.from,
      to: range.to,
      onlyMapped: true,
      sort: origin == null ? FeedSort.time : FeedSort.distance,
      limit: 200,
      offset: 0,
    );
    final eventsState = ref.watch(eventsFeedProvider(query));
    final events = eventsState.value ?? const <EventSummary>[];
    final groups = groupEventMarkers(events);
    final staticData = ref.watch(staticDataProvider).value;
    final position = ref.watch(userLocationProvider).value;
    final theme = context.theme;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: _options!,
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'app.project.kel4',
            ),
            if (position != null)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: LatLng(position.latitude, position.longitude),
                    radius: 7,
                    color: theme.colors.primary,
                    borderStrokeWidth: 2,
                    borderColor: theme.colors.primaryForeground,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                for (final group in groups)
                  Marker(
                    key: ValueKey(group.key),
                    point: group.point,
                    width: 180,
                    height: 40,
                    child: EventMarker(
                      event: group.top,
                      otherCount: group.othersCount,
                      onPress: () {
                        if (group.isStack) {
                          _openStack(group);
                        } else {
                          context.push(AppRoutes.event(group.top.id));
                        }
                      },
                    ),
                  ),
              ],
            ),
            SimpleAttributionLayer(
              backgroundColor: theme.colors.background,
              foregroundColor: theme.colors.mutedForeground,
              builder: (context) => Text(
                S.osmAttribution,
                style: theme.typography.body.xs.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
            ),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: FCard(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final span in _DateSpan.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _SpanChip(
                              label: _spanLabel(span),
                              selected: span == _span,
                              onPress: () => setState(() => _span = span),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FButton(
                      variant: .outline,
                      size: .sm,
                      mainAxisSize: MainAxisSize.min,
                      onPress: staticData == null ? null : _openFilters,
                      child: const Text(S.filter),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (eventsState.hasError)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: _MapMessageCard(
              message: errorMessage(eventsState.error!),
              onRetry: () => ref.invalidate(eventsFeedProvider(query)),
            ),
          )
        else if (eventsState.hasValue && events.isEmpty)
          const Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: IgnorePointer(
              child: _MapMessageCard(message: S.noEventsMap),
            ),
          )
        else if (eventsState.isLoading && !eventsState.hasValue)
          const Center(child: FCircularProgress()),
      ],
    );
  }
}

class _SpanChip extends StatelessWidget {
  const _SpanChip({
    required this.label,
    required this.selected,
    required this.onPress,
  });

  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => FTappable(
    onPress: onPress,
    semanticsLabel: label,
    child: FBadge(
      variant: selected ? FBadgeVariant.primary : FBadgeVariant.secondary,
      child: Text(label),
    ),
  );
}

class _MapMessageCard extends StatelessWidget {
  const _MapMessageCard({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return FCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.typography.body.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              FButton(
                size: .sm,
                mainAxisSize: MainAxisSize.min,
                onPress: onRetry,
                child: const Text(S.retry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
