import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:tikum/app/router.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/core/widgets/async_view.dart';
import 'package:tikum/core/widgets/confirm_dialog.dart';
import 'package:tikum/core/widgets/toast.dart';
import 'package:tikum/features/auth/providers/auth_providers.dart';
import 'package:tikum/features/events/domain/event_summary.dart';
import 'package:tikum/features/events/presentation/widgets/event_card.dart';
import 'package:tikum/features/events/providers/event_providers.dart';
import 'package:tikum/features/profile/presentation/widgets/profile_header.dart';
import 'package:tikum/features/profile/providers/profile_providers.dart';
import 'package:tikum/features/static_data/providers/static_data_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _tab = 0;

  Future<void> _confirmSignOut() async {
    final confirmed = await confirmDialog(
      context,
      title: S.logout,
      message: S.logoutConfirm,
      confirmLabel: S.logout,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (error) {
      if (mounted) {
        showToast(context, errorMessage(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(myProfileProvider);
    final profile = profileState.value;
    final email = ref.watch(currentUserProvider)?.email;
    final staticData = ref.watch(staticDataProvider).value;
    final joinedEvents = ref.watch(joinedEventsProvider);
    final hostedEvents = ref.watch(hostedEventsProvider);

    if (profileState.hasError && profile == null) {
      final theme = context.theme;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage(profileState.error!),
                textAlign: TextAlign.center,
                style: theme.typography.body.sm,
              ),
              const SizedBox(height: 16),
              FButton(
                onPress: () => ref.read(myProfileProvider.notifier).refresh(),
                child: const Text(S.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (profile == null) {
      return const Center(child: FCircularProgress());
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: ProfileHeader(
            profile: profile,
            email: email,
            staticData: staticData,
            onEdit: () => context.push(AppRoutes.profileEdit),
            onSignOut: _confirmSignOut,
          ),
        ),
        Expanded(
          child: FTabs(
            control: FTabControl.lifted(
              index: _tab,
              onChange: (index) => setState(() => _tab = index),
            ),
            expands: true,
            children: [
              FTabEntry(
                label: const Text(S.asGuest),
                child: _EventList(
                  state: joinedEvents,
                  emptyMessage: S.noJoinedEvents,
                  onRetry: () => ref.invalidate(joinedEventsProvider),
                ),
              ),
              FTabEntry(
                label: const Text(S.asHost),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FButton(
                          size: .sm,
                          mainAxisSize: MainAxisSize.min,
                          onPress: () => context.push(AppRoutes.eventNew),
                          child: const Text(S.createEvent),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _EventList(
                        state: hostedEvents,
                        emptyMessage: S.noHostedEvents,
                        showCancelled: true,
                        onRetry: () => ref.invalidate(hostedEventsProvider),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList({
    required this.state,
    required this.emptyMessage,
    required this.onRetry,
    this.showCancelled = false,
  });

  final AsyncValue<List<EventSummary>> state;
  final String emptyMessage;
  final VoidCallback onRetry;
  final bool showCancelled;

  @override
  Widget build(BuildContext context) => AsyncView<List<EventSummary>>(
    value: state,
    emptyMessage: emptyMessage,
    onRetry: onRetry,
    builder: (context, events) => ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      itemCount: events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final event = events[index];
        return EventCard(
          event: event,
          showCancelled: showCancelled,
          onTap: () => context.push(AppRoutes.event(event.id)),
        );
      },
    ),
  );
}
