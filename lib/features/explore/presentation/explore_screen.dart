import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:tikum/app/router.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/core/widgets/async_view.dart';
import 'package:tikum/features/events/domain/event_filters.dart';
import 'package:tikum/features/events/domain/feed_sort.dart';
import 'package:tikum/features/events/presentation/widgets/event_card.dart';
import 'package:tikum/features/events/presentation/widgets/event_filter_sheet.dart';
import 'package:tikum/features/explore/providers/explore_controller.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final TextEditingController _searchController;
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final controller = ref.read(exploreControllerProvider.notifier);
    _searchController = TextEditingController(text: controller.search)
      ..addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    final value = _searchController.text;
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) {
        return;
      }
      ref.read(exploreControllerProvider.notifier).setSearch(value);
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.maxScrollExtent - position.pixels <= 200) {
      ref.read(exploreControllerProvider.notifier).loadMore();
    }
  }

  Future<void> _openFilters() async {
    final data = ref.read(staticDataProvider).value;
    if (data == null) {
      return;
    }
    final controller = ref.read(exploreControllerProvider.notifier);
    final result = await showEventFilterSheet(
      context,
      initial: controller.filters,
      categories: data.categories,
      campuses: data.campuses,
      majors: data.majors,
    );
    if (result != null) {
      await controller.setFilters(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(exploreControllerProvider.notifier);
    final value = ref.watch(exploreControllerProvider);
    final staticData = ref.watch(staticDataProvider).value;
    final filters = controller.filters;
    final fromDate = controller.fromDate;
    final toDate = controller.toDate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: FTextField(
            control: FTextFieldControl.managed(controller: _searchController),
            hint: S.searchHint,
            prefixBuilder: (context, style, variants) =>
                FTextField.prefixIconBuilder(
                  context,
                  style,
                  variants,
                  context.theme.icons.search(context),
                ),
            clearable: (value) => value.text.isNotEmpty,
            textInputAction: TextInputAction.search,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FSelect<FeedSort>(
                  control: FSelectControl.lifted(
                    value: controller.sort,
                    onChange: (value) {
                      if (value != null) {
                        controller.setSort(value);
                      }
                    },
                  ),
                  items: const {
                    S.sortTime: FeedSort.time,
                    S.sortDistance: FeedSort.distance,
                    S.sortGuests: FeedSort.guests,
                  },
                  label: const Text(S.sort),
                  hint: S.sortTime,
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
        if (!filters.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final id in filters.categoryIds)
                  if (staticData?.categoryById(id)?.name case final name?)
                    _FilterChip(
                      label: name,
                      onRemove: () => controller.setFilters(
                        filters.copyWith(
                          categoryIds: filters.categoryIds
                              .where((value) => value != id)
                              .toList(),
                        ),
                      ),
                    ),
                for (final id in filters.campusIds)
                  if (staticData?.campusById(id)?.name case final name?)
                    _FilterChip(
                      label: name,
                      onRemove: () => controller.setFilters(
                        filters.copyWith(
                          campusIds: filters.campusIds
                              .where((value) => value != id)
                              .toList(),
                        ),
                      ),
                    ),
                for (final id in filters.majorIds)
                  if (staticData?.majorById(id)?.name case final name?)
                    _FilterChip(
                      label: name,
                      onRemove: () => controller.setFilters(
                        filters.copyWith(
                          majorIds: filters.majorIds
                              .where((value) => value != id)
                              .toList(),
                        ),
                      ),
                    ),
                FButton(
                  variant: .ghost,
                  size: .sm,
                  onPress: () => controller.setFilters(EventFilters()),
                  child: const Text(S.clear),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FDateField.calendar(
                      selectionControl: FDateSelectionControl.liftedSingle(
                        value: fromDate,
                        onChange: (value) =>
                            controller.setDateRange(from: value, to: toDate),
                      ),
                      label: const Text(S.dateFrom),
                      clearable: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FDateField.calendar(
                      selectionControl: FDateSelectionControl.liftedSingle(
                        value: toDate,
                        onChange: (value) =>
                            controller.setDateRange(from: fromDate, to: value),
                      ),
                      label: const Text(S.dateTo),
                      clearable: true,
                    ),
                  ),
                ],
              ),
              if (fromDate != null || toDate != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: FButton(
                    variant: .ghost,
                    size: .sm,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () => controller.setDateRange(),
                    child: const Text(S.clearDates),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: AsyncView<ExploreState>(
            value: value,
            emptyMessage: S.noEventsSearch,
            isEmpty: (state) => state.events.isEmpty,
            onRetry: controller.reload,
            builder: (context, state) => _buildList(state),
          ),
        ),
      ],
    );
  }

  Widget _buildList(ExploreState state) {
    final hasFooter =
        state.loadingMore || state.loadMoreError != null || !state.hasMore;
    final itemCount = state.events.length + (hasFooter ? 1 : 0);

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= state.events.length) {
          return _Footer(state: state);
        }
        final event = state.events[index];
        return EventCard(
          event: event,
          onTap: () => context.push(AppRoutes.event(event.id)),
        );
      },
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.state});

  final ExploreState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;

    if (state.loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: Center(child: FCircularProgress()),
      );
    }

    if (state.loadMoreError case final error?) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Text(
              errorMessage(error),
              textAlign: TextAlign.center,
              style: theme.typography.body.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 8),
            FButton(
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              onPress: () =>
                  ref.read(exploreControllerProvider.notifier).loadMore(),
              child: const Text(S.retry),
            ),
          ],
        ),
      );
    }

    if (!state.hasMore) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: Text(
            S.noMoreEvents,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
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
