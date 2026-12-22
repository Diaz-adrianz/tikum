import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = S.confirm,
  bool destructive = false,
}) async {
  final result = await showFDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext, style, animation) => FDialog(
      animation: animation,
      builder: (context, _) {
        final theme = context.theme;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: theme.typography.body.lg.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.typography.body.sm.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FButton(
                    variant: .outline,
                    size: .sm,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () => Navigator.of(dialogContext).pop(false),
                    child: const Text(S.cancel),
                  ),
                  const SizedBox(width: 8),
                  FButton(
                    variant: destructive ? .destructive : .primary,
                    size: .sm,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () => Navigator.of(dialogContext).pop(true),
                    child: Text(confirmLabel),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
  return result ?? false;
}
