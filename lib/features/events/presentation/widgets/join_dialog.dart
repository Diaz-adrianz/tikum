import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tikum/core/strings.dart';
import 'package:tikum/core/utils/external_links.dart';
import 'package:tikum/core/widgets/toast.dart';

Future<({String? message, bool formCompleted})?> showJoinDialog(
  BuildContext context, {
  required bool requiresForm,
  String? formUrl,
}) => showFDialog<({String? message, bool formCompleted})>(
  context: context,
  useRootNavigator: true,
  builder: (_, _, animation) => FDialog(
    animation: animation,
    builder: (context, _) =>
        _JoinDialog(requiresForm: requiresForm, formUrl: formUrl),
  ),
);

class _JoinDialog extends StatefulWidget {
  const _JoinDialog({required this.requiresForm, required this.formUrl});

  final bool requiresForm;
  final String? formUrl;

  @override
  State<_JoinDialog> createState() => _JoinDialogState();
}

class _JoinDialogState extends State<_JoinDialog> {
  final _message = TextEditingController();
  bool _consent = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _openForm() async {
    final url = widget.formUrl;
    if (url == null) {
      return;
    }
    final opened = await launchExternal(url);
    if (!opened && mounted) {
      showToast(context, S.noHandler, error: true);
    }
  }

  void _submit() {
    final message = _message.text.trim();
    Navigator.of(context).pop((
      message: message.isEmpty ? null : message,
      formCompleted: widget.requiresForm && _consent,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final canSubmit = !widget.requiresForm || _consent;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            S.joinTitle,
            style: theme.typography.body.lg.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          FTextField(
            control: FTextFieldControl.managed(controller: _message),
            label: const Text(S.message),
            hint: S.messageHint,
            maxLength: 280,
            maxLines: 3,
          ),
          if (widget.requiresForm) ...[
            const SizedBox(height: 12),
            if (widget.formUrl != null)
              Align(
                alignment: Alignment.centerLeft,
                child: FButton(
                  variant: .outline,
                  size: .sm,
                  mainAxisSize: MainAxisSize.min,
                  onPress: _openForm,
                  child: const Text(S.formLink),
                ),
              ),
            const SizedBox(height: 12),
            FCheckbox(
              value: _consent,
              onChange: (value) => setState(() => _consent = value),
              label: const Text(S.formConsent),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              FButton(
                variant: .outline,
                size: .sm,
                mainAxisSize: MainAxisSize.min,
                onPress: () => Navigator.of(context).pop(),
                child: const Text(S.cancel),
              ),
              const SizedBox(width: 8),
              FButton(
                size: .sm,
                mainAxisSize: MainAxisSize.min,
                onPress: canSubmit ? _submit : null,
                child: const Text(S.joinEvent),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
