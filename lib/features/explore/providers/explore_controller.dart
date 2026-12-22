import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tikum/core/utils/datetime.dart';
import 'package:tikum/features/events/data/event_repository.dart';
import 'package:tikum/features/events/domain/event_feed_query.dart';
import 'package:tikum/features/events/domain/event_filters.dart';
import 'package:tikum/features/events/domain/event_summary.dart';
import 'package:tikum/features/events/domain/feed_sort.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

const _unset = Object();

class ExploreState {
  const ExploreState({
    required this.events,
    required this.query,
    required this.hasMore,
    required this.loadingMore,
    this.loadMoreError,
  });

  final List<EventSummary> events;
  final EventFeedQuery query;
  final bool hasMore;
  final bool loadingMore;
  final Object? loadMoreError;

  ExploreState copyWith({
    List<EventSummary>? events,
    EventFeedQuery? query,
    bool? hasMore,
    bool? loadingMore,
    Object? loadMoreError = _unset,
  }) => ExploreState(
    events: events ?? this.events,
    query: query ?? this.query,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreError: identical(loadMoreError, _unset)
        ? this.loadMoreError
        : loadMoreError,
  );
}

final exploreControllerProvider =
    AsyncNotifierProvider<ExploreController, ExploreState>(
      ExploreController.new,
    );

class ExploreController extends AsyncNotifier<ExploreState> {
  static const pageSize = 20;

  late EventFilters _filters;
  String _search = '';
  FeedSort _sort = FeedSort.time;
  DateTime? _fromDate;
  DateTime? _toDate;
  int _requestId = 0;
  bool _initialized = false;

  EventFilters get filters => _filters;
  String get search => _search;
  FeedSort get sort => _sort;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  @override
  Future<ExploreState> build() async {
    final scope = ref.read(campusScopeProvider);
    _filters = EventFilters(campusIds: scope == null ? const [] : [scope]);
    _search = '';
    _sort = FeedSort.time;
    _fromDate = null;
    _toDate = null;
    _initialized = true;

    ref.listen<int?>(campusScopeProvider, (_, next) {
      final campusIds = next == null ? const <int>[] : [next];
      if (listEquals(_filters.campusIds, campusIds)) {
        return;
      }
      _filters = _filters.copyWith(campusIds: campusIds);
      if (_initialized) {
        unawaited(_reload());
      }
    });

    final token = ++_requestId;
    final query = _buildQuery();
    final page = await ref.read(eventRepositoryProvider).fetchFeed(query);
    if (token != _requestId) {
      return state.value ?? _stateFromPage(query, page);
    }
    return _stateFromPage(query, page);
  }

  EventFeedQuery _buildQuery({int offset = 0}) => EventFeedQuery(
    search: _search,
    categoryIds: _filters.categoryIds,
    campusIds: _filters.campusIds,
    majorIds: _filters.majorIds,
    from: _fromDate == null ? null : dayRangeJakarta(_fromDate!).from,
    to: _toDate == null ? null : dayRangeJakarta(_toDate!).to,
    sort: _sort,
    limit: pageSize,
    offset: offset,
  );

  ExploreState _stateFromPage(EventFeedQuery query, List<EventSummary> page) =>
      ExploreState(
        events: List.unmodifiable(page),
        query: query,
        hasMore: page.length >= pageSize,
        loadingMore: false,
      );

  Future<void> setSearch(String value) async {
    if (value == _search) {
      return;
    }
    _search = value;
    await _reload();
  }

  Future<void> setFilters(EventFilters filters) async {
    if (filters == _filters) {
      return;
    }
    _filters = filters;
    await _reload();
  }

  Future<void> setDateRange({DateTime? from, DateTime? to}) async {
    if (from == _fromDate && to == _toDate) {
      return;
    }
    _fromDate = from;
    _toDate = to;
    await _reload();
  }

  Future<void> setSort(FeedSort sort) async {
    if (sort == _sort) {
      return;
    }
    _sort = sort;
    await _reload();
  }

  Future<void> reload() => _reload();

  Future<void> _reload() async {
    final token = ++_requestId;
    final query = _buildQuery();
    state = const AsyncLoading<ExploreState>();
    try {
      final page = await ref.read(eventRepositoryProvider).fetchFeed(query);
      if (token != _requestId) {
        return;
      }
      state = AsyncData(_stateFromPage(query, page));
    } catch (error, stackTrace) {
      if (token != _requestId) {
        return;
      }
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.loadingMore || !current.hasMore) {
      return;
    }

    final token = _requestId;
    final query = current.query.copyWith(offset: current.events.length);
    state = AsyncData(
      current.copyWith(query: query, loadingMore: true, loadMoreError: null),
    );

    try {
      final page = await ref.read(eventRepositoryProvider).fetchFeed(query);
      if (token != _requestId) {
        return;
      }
      final latest = state.value;
      if (latest == null) {
        return;
      }
      state = AsyncData(
        ExploreState(
          events: List.unmodifiable([...latest.events, ...page]),
          query: query,
          hasMore: page.length >= pageSize,
          loadingMore: false,
        ),
      );
    } catch (error) {
      if (token != _requestId) {
        return;
      }
      final latest = state.value;
      if (latest == null) {
        return;
      }
      state = AsyncData(
        latest.copyWith(loadingMore: false, loadMoreError: error),
      );
    }
  }
}
