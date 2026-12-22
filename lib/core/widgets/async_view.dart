import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/errors.dart';

class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.builder,
    this.emptyMessage,
    this.isEmpty,
    this.onRetry,
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) builder;
  final String? emptyMessage;
  final bool Function(T data)? isEmpty;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return value.when(
      loading: () => const Center(child: FCircularProgress()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage(error),
                textAlign: TextAlign.center,
                style: theme.typography.body.sm,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                FButton(onPress: onRetry, child: const Text(S.retry)),
              ],
            ],
          ),
        ),
      ),
      data: (data) {
        final empty = isEmpty?.call(data) ?? (data is Iterable && data.isEmpty);
        if (empty && emptyMessage != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                emptyMessage!,
                textAlign: TextAlign.center,
                style: theme.typography.body.sm.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
            ),
          );
        }
        return builder(context, data);
      },
    );
  }
}
