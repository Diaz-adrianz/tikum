import 'package:add_2_calendar/add_2_calendar.dart' as add2calendar;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:tikum/app/router.dart';
import 'package:tikum/core/location/location_providers.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/datetime.dart';
import 'package:tikum/core/utils/distance.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/core/utils/external_links.dart';
import 'package:tikum/core/widgets/async_view.dart';
import 'package:tikum/core/widgets/confirm_dialog.dart';
import 'package:tikum/core/widgets/toast.dart';
import 'package:tikum/features/auth/providers/auth_providers.dart';
import 'package:tikum/features/events/data/event_repository.dart';
import 'package:tikum/features/events/domain/event.dart';
import 'package:tikum/features/events/domain/event_detail.dart';
import 'package:tikum/features/events/presentation/widgets/event_map_preview.dart';
import 'package:tikum/features/events/presentation/widgets/guest_details_sheet.dart';
import 'package:tikum/features/events/presentation/widgets/join_dialog.dart';
import 'package:tikum/features/events/presentation/widgets/occupancy_badge.dart';
import 'package:tikum/features/events/providers/event_providers.dart';
import 'package:tikum/features/guests/data/guest_repository.dart';
import 'package:tikum/features/guests/domain/guest.dart';
import 'package:tikum/features/guests/presentation/widgets/guest_card.dart';
import 'package:tikum/features/guests/providers/guest_providers.dart';
import 'package:tikum/features/static_data/domain/static_data.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  bool _busy = false;

  void _refresh() {
    ref
      ..invalidate(eventDetailProvider(widget.eventId))
      ..invalidate(eventGuestsProvider(widget.eventId))
      ..invalidate(guestDetailsProvider(widget.eventId))
      ..invalidate(eventsFeedProvider)
      ..invalidate(joinedEventsProvider)
      ..invalidate(hostedEventsProvider);
  }

  Future<void> _openForm(String url) async {
    final opened = await launchExternal(url);
    if (!opened && mounted) {
      showToast(context, S.noHandler, error: true);
    }
  }

  Future<void> _openDirections(Event event) async {
    final latitude = event.latitude;
    final longitude = event.longitude;
    if (latitude == null || longitude == null) {
      return;
    }
    final opened = await launchDirections(
      latitude: latitude,
      longitude: longitude,
    );
    if (!opened && mounted) {
      showToast(context, S.noHandler, error: true);
    }
  }

  Future<void> _addToCalendar(Event event) async {
    final location = [event.locationName, ?event.locationDetail].join(', ');
    try {
      final added = await add2calendar.Add2Calendar.addEvent2Cal(
        add2calendar.Event(
          title: event.title,
          description: event.description,
          location: location,
          startDate: event.startAt,
          endDate: event.endAt,
        ),
      );
      if (!added && mounted) {
        showToast(context, S.noHandler, error: true);
      }
    } catch (_) {
      if (mounted) {
        showToast(context, S.noHandler, error: true);
      }
    }
  }

  String? _joinDisabledReason(Event event, int guests) {
    final now = DateTime.now().toUtc();
    if (event.isCancelled) {
      return S.eventCancelledReason;
    }
    if (now.isAfter(event.endAt)) {
      return S.eventEndedReason;
    }
    final deadline = event.registrationDeadline;
    if (deadline != null && now.isAfter(deadline)) {
      return S.registrationClosedReason;
    }
    final capacity = event.capacity;
    if (capacity != null && guests >= capacity) {
      return S.eventFullReason;
    }
    return null;
  }

  Future<void> _join(EventDetail detail) async {
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) {
      return;
    }
    final result = await showJoinDialog(
      context,
      requiresForm: detail.event.requiresForm,
      formUrl: detail.event.formUrl,
    );
    if (result == null || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(guestRepositoryProvider)
          .join(
            eventId: widget.eventId,
            userId: userId,
            message: result.message,
            formCompleted: result.formCompleted,
          );
      if (!mounted) {
        return;
      }
      showToast(context, S.joinedSuccess);
      _refresh();
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = errorMessage(error);
      showToast(
        context,
        message == S.genericError ? S.joinError : message,
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _leave() async {
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) {
      return;
    }
    final confirmed = await confirmDialog(
      context,
      title: S.leaveTitle,
      message: S.leaveConfirm,
      confirmLabel: S.leaveEvent,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(guestRepositoryProvider)
          .leave(eventId: widget.eventId, userId: userId);
      if (!mounted) {
        return;
      }
      showToast(context, S.leftSuccess);
      _refresh();
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = errorMessage(error);
      showToast(
        context,
        message == S.genericError ? S.leaveError : message,
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _deleteEvent() async {
    if (_busy) {
      return;
    }
    final confirmed = await confirmDialog(
      context,
      title: S.deleteEvent,
      message: S.deleteConfirm,
      confirmLabel: S.deleteEvent,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await ref.read(eventRepositoryProvider).delete(widget.eventId);
      if (!mounted) {
        return;
      }
      ref
        ..invalidate(eventDetailProvider(widget.eventId))
        ..invalidate(eventGuestsProvider(widget.eventId))
        ..invalidate(guestDetailsProvider(widget.eventId))
        ..invalidate(eventsFeedProvider)
        ..invalidate(joinedEventsProvider)
        ..invalidate(hostedEventsProvider);
      showToast(context, S.deleteSuccess);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.profile);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = errorMessage(error);
      showToast(
        context,
        message == S.genericError ? S.deleteError : message,
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _kickGuest(String userId) async {
    if (_busy) {
      return;
    }
    final confirmed = await confirmDialog(
      context,
      title: S.kickGuest,
      message: S.kickConfirm,
      confirmLabel: S.kickGuest,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(guestRepositoryProvider)
          .kick(eventId: widget.eventId, userId: userId);
      if (!mounted) {
        return;
      }
      showToast(context, S.kickSuccess);
      ref
        ..invalidate(eventDetailProvider(widget.eventId))
        ..invalidate(eventGuestsProvider(widget.eventId))
        ..invalidate(guestDetailsProvider(widget.eventId))
        ..invalidate(eventsFeedProvider)
        ..invalidate(hostedEventsProvider);
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = errorMessage(error);
      showToast(
        context,
        message == S.genericError ? S.kickError : message,
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _openGuestDetails(Guest guest) {
    showGuestDetailsLoaderSheet(
      context,
      eventId: widget.eventId,
      userId: guest.userId,
      onKick: () => _kickGuest(guest.userId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailState = ref.watch(eventDetailProvider(widget.eventId));
    final guestsState = ref.watch(eventGuestsProvider(widget.eventId));
    final origin = ref.watch(originLatLngProvider).value;
    final staticData = ref.watch(staticDataProvider).value;
    final userId = ref.watch(currentUserProvider)?.id;
    final detail = detailState.value;
    final isHost = detail != null && detail.event.creatorId == userId;

    return FScaffold(
      header: FHeader.nested(
        title: const Text(S.appName),
        prefixes: [
          FHeaderAction.back(
            onPress: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.calendar),
          ),
        ],
        suffixes: [
          if (isHost)
            FPopoverMenu(
              menuBuilder: (context, controller, _) => [
                FItemGroup.group(
                  children: [
                    FItem(
                      prefix: const Icon(FLucideIcons.pencil),
                      title: const Text(S.editEvent),
                      onPress: () {
                        controller.hide();
                        context.push(AppRoutes.eventEdit(widget.eventId));
                      },
                    ),
                    FItem(
                      variant: FItemVariant.destructive,
                      prefix: const Icon(FLucideIcons.trash2),
                      title: const Text(S.deleteEvent),
                      onPress: () {
                        controller.hide();
                        _deleteEvent();
                      },
                    ),
                  ],
                ),
              ],
              builder: (context, controller, _) => FHeaderAction(
                icon: const Icon(FLucideIcons.ellipsis),
                onPress: controller.toggle,
                semanticsLabel: S.eventMenu,
              ),
            ),
        ],
      ),
      child: AsyncView<EventDetail>(
        value: detailState,
        onRetry: () => ref.invalidate(eventDetailProvider(widget.eventId)),
        builder: (context, detail) => _buildContent(
          context,
          detail,
          guestsState,
          origin,
          staticData,
          userId,
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    EventDetail detail,
    AsyncValue<List<Guest>> guestsState,
    LatLng? origin,
    StaticData? staticData,
    String? userId,
  ) {
    final theme = context.theme;
    final event = detail.event;
    final mutedStyle = theme.typography.body.sm.copyWith(
      color: theme.colors.mutedForeground,
    );
    final target = event.hasCoordinates
        ? LatLng(event.latitude!, event.longitude!)
        : null;
    final distanceKm = origin != null && target != null
        ? const Distance().as(LengthUnit.Kilometer, origin, target)
        : null;
    final isHost = userId != null && event.creatorId == userId;
    final majorNames = _majorNames(detail, staticData);
    final deadline = event.registrationDeadline;
    final deadlineText = deadline == null
        ? S.notFilled
        : '${formatDateOnly(deadline)} · ${formatTimeOnly(deadline)} ${S.wib}';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Poster(event: event),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(event.title, style: theme.typography.display.sm),
            ),
            if (event.isCancelled) ...[
              const SizedBox(width: 8),
              FBadge(
                variant: FBadgeVariant.destructive,
                child: const Text(S.eventCancelled),
              ),
            ],
          ],
        ),
        if (event.capacity != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OccupancyBadge(
              guests: detail.guestCount,
              capacity: event.capacity,
            ),
          ),
        ],
        const SizedBox(height: 16),
        FCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DetailRow(
                  label: S.hostAlias,
                  value: event.hostAlias ?? S.notFilled,
                ),
                _DetailRow(
                  label: S.category,
                  value:
                      staticData?.categoryById(event.categoryId)?.name ??
                      S.notFilled,
                ),
                _DetailRow(
                  label: S.campus,
                  value:
                      staticData?.campusById(event.campusId)?.name ??
                      S.notFilled,
                ),
                _DetailRow(label: S.targetMajors, value: majorNames),
                _DetailRow(
                  label: S.schedule,
                  value: formatEventSchedule(event.startAt, event.endAt),
                ),
                _DetailRow(label: S.registrationDeadline, value: deadlineText),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const _SectionTitle(S.description),
        const SizedBox(height: 8),
        Text(
          event.description ?? S.notFilled,
          style: theme.typography.body.sm.copyWith(height: 1.5),
        ),
        const SizedBox(height: 20),
        const _SectionTitle(S.location),
        const SizedBox(height: 8),
        Text(
          event.locationName,
          style: theme.typography.body.md.copyWith(fontWeight: FontWeight.w500),
        ),
        if (event.locationDetail case final locationDetail?) ...[
          const SizedBox(height: 4),
          Text(locationDetail, style: mutedStyle),
        ],
        if (distanceKm != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                FLucideIcons.mapPin,
                size: 16,
                color: theme.colors.mutedForeground,
              ),
              const SizedBox(width: 6),
              Text(
                '${S.distance}: ${formatDistanceKm(distanceKm)}',
                style: mutedStyle,
              ),
            ],
          ),
        ],
        if (event.hasCoordinates) ...[
          const SizedBox(height: 12),
          EventMapPreview(
            latitude: event.latitude!,
            longitude: event.longitude!,
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (event.formUrl != null)
              FButton(
                variant: .outline,
                size: .sm,
                mainAxisSize: MainAxisSize.min,
                onPress: () => _openForm(event.formUrl!),
                child: const Text(S.formLink),
              ),
            FButton(
              variant: .outline,
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              onPress: () => _addToCalendar(event),
              child: const Text(S.addToCalendar),
            ),
            if (event.hasCoordinates)
              FButton(
                variant: .outline,
                size: .sm,
                mainAxisSize: MainAxisSize.min,
                onPress: () => _openDirections(event),
                child: const Text(S.directions),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _buildJoinAction(context, detail),
        const SizedBox(height: 24),
        const _SectionTitle(S.guestList),
        const SizedBox(height: 8),
        AsyncView<List<Guest>>(
          value: guestsState,
          emptyMessage: S.noGuests,
          onRetry: () => ref.invalidate(eventGuestsProvider(widget.eventId)),
          builder: (context, guests) => Column(
            children: [
              for (var index = 0; index < guests.length; index++) ...[
                if (index > 0) const SizedBox(height: 8),
                GuestCard(
                  guest: guests[index],
                  onTap: isHost ? () => _openGuestDetails(guests[index]) : null,
                  onKick: isHost
                      ? () => _kickGuest(guests[index].userId)
                      : null,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildJoinAction(BuildContext context, EventDetail detail) {
    final theme = context.theme;
    if (detail.myGuest != null) {
      return FButton(
        variant: .outline,
        onPress: _busy ? null : _leave,
        child: _busy
            ? const SizedBox.square(dimension: 16, child: FCircularProgress())
            : const Text(S.leaveEvent),
      );
    }

    final reason = _joinDisabledReason(detail.event, detail.guestCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FButton(
          onPress: _busy || reason != null ? null : () => _join(detail),
          child: _busy
              ? const SizedBox.square(dimension: 16, child: FCircularProgress())
              : const Text(S.joinEvent),
        ),
        if (reason != null) ...[
          const SizedBox(height: 8),
          Text(
            reason,
            textAlign: TextAlign.center,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}

String _majorNames(EventDetail detail, StaticData? staticData) {
  if (detail.majorIds.isEmpty) {
    return S.allMajors;
  }
  final names = [
    for (final id in detail.majorIds) ?staticData?.majorById(id)?.name,
  ];
  return names.isEmpty ? S.allMajors : names.join(', ');
}

class _Poster extends StatelessWidget {
  const _Poster({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final placeholder = Image.asset(
      'assets/images/placeholder.png',
      fit: BoxFit.cover,
    );

    return ClipRRect(
      borderRadius: theme.style.borderRadius.lg,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: event.posterUrl == null
            ? placeholder
            : CachedNetworkImage(
                imageUrl: event.posterUrl!,
                fit: BoxFit.cover,
                placeholder: (_, _) => placeholder,
                errorWidget: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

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
            width: 120,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.theme.typography.body.lg.copyWith(
      fontWeight: FontWeight.w600,
    ),
  );
}
