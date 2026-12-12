import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

void showToast(BuildContext context, String message, {bool error = false}) {
  showFToast(
    context: context,
    title: Text(message),
    variant: error ? FToastVariant.destructive : FToastVariant.primary,
    duration: const Duration(seconds: 3),
  );
}
