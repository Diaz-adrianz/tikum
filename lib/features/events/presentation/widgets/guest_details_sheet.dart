import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/datetime.dart';
import 'package:tikum/core/utils/errors.dart';
import 'package:tikum/features/guests/domain/guest_details.dart';
import 'package:tikum/features/guests/providers/guest_providers.dart';

Future<void> showGuestDetailsSheet(
  BuildContext context,
  GuestDetails guest, {
  VoidCallback? onKick,
}) => showFSheet<void>(
  context: context,
  side: FLayout.btt,
  useRootNavigator: true,
  mainAxisMaxRatio: 0.85,
  builder: (sheetContext) => _GuestDetailsContent(
    guest: guest,
    onKick: onKick == null
        ? null
        : () {
            Navigator.of(sheetContext).pop();
            onKick();
          },
  ),
);

Future<void> showGuestDetailsLoaderSheet(
  BuildContext context, {
  required String eventId,
  required String userId,
  VoidCallback? onKick,
}) => showFSheet<void>(
  context: context,
  side: FLayout.btt,
  useRootNavigator: true,
  mainAxisMaxRatio: 0.85,
  builder: (sheetContext) => _GuestDetailsLoader(
    eventId: eventId,
    userId: userId,
    onKick: onKick == null
        ? null
        : () {
            Navigator.of(sheetContext).pop();
            onKick();
          },
  ),
);

class _GuestDetailsLoader extends ConsumerWidget {
  const _GuestDetailsLoader({
    required this.eventId,
    required this.userId,
    this.onKick,
  });

  final String eventId;
  final String userId;
  final VoidCallback? onKick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final state = ref.watch(guestDetailsProvider(eventId));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.background,
        borderRadius: theme.style.borderRadius.lg,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: state.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: FCircularProgress()),
            ),
            error: (error, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  errorMessage(error),
                  textAlign: TextAlign.center,
                  style: theme.typography.body.sm,
                ),
                const SizedBox(height: 16),
                FButton(
                  onPress: () => ref.invalidate(guestDetailsProvider(eventId)),
                  child: const Text(S.retry),
                ),
              ],
            ),
            data: (guests) {
              GuestDetails? guest;
              for (final item in guests) {
                if (item.userId == userId) {
                  guest = item;
                  break;
                }
              }
              if (guest == null) {
                return Text(
                  S.guestFallback,
                  style: theme.typography.body.sm.copyWith(
                    color: theme.colors.mutedForeground,
                  ),
                );
              }
              return _GuestDetailsView(guest: guest, onKick: onKick);
            },
          ),
        ),
      ),
    );
  }
}

class _GuestDetailsContent extends StatelessWidget {
  const _GuestDetailsContent({required this.guest, this.onKick});

  final GuestDetails guest;
  final VoidCallback? onKick;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.background,
        borderRadius: theme.style.borderRadius.lg,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: _GuestDetailsView(guest: guest, onKick: onKick),
        ),
      ),
    );
  }
}

class _GuestDetailsView extends StatelessWidget {
  const _GuestDetailsView({required this.guest, this.onKick});

  final GuestDetails guest;
  final VoidCallback? onKick;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final joined = guest.joinedAt;
    final joinedText =
        '${formatDateOnly(joined)} · ${formatTimeOnly(joined)} ${S.wib}';
    final formStatus = guest.formCompleted
        ? S.formCompleted
        : S.formNotCompleted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          S.guestDetails,
          style: theme.typography.body.lg.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        _DetailsRow(label: S.fullName, value: guest.fullName ?? S.notFilled),
        _DetailsRow(
          label: S.studentNumber,
          value: guest.studentNumber ?? S.notFilled,
        ),
        _DetailsRow(label: S.faculty, value: guest.faculty ?? S.notFilled),
        _DetailsRow(label: S.formCompleted, value: formStatus),
        _DetailsRow(label: S.message, value: guest.message ?? S.notFilled),
        _DetailsRow(label: S.joinedAt, value: joinedText),
        if (onKick != null) ...[
          const SizedBox(height: 16),
          FButton(
            variant: .destructive,
            onPress: onKick,
            child: const Text(S.kickGuest),
          ),
        ],
      ],
    );
  }
}

class _DetailsRow extends StatelessWidget {
  const _DetailsRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.typography.body.xs.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.typography.body.sm.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
