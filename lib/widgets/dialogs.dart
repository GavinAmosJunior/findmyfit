import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Asks for confirmation with the platform's own alert style (an iOS alert
/// on iPhone, a Material dialog on Android). Returns true if confirmed.
///
/// Use only for actions that can't be undone; everything else gets an Undo.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  String? body,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final ios = Theme.of(context).platform == TargetPlatform.iOS;

  Widget action(String label, bool value, {bool isDefault = false, bool isDestructive = false}) {
    if (ios) {
      return CupertinoDialogAction(
        isDefaultAction: isDefault,
        isDestructiveAction: isDestructive,
        onPressed: () => Navigator.pop(context, value),
        child: Text(label),
      );
    }
    return TextButton(
      onPressed: () => Navigator.pop(context, value),
      style: isDestructive ? TextButton.styleFrom(foregroundColor: context.colors.error) : null,
      child: Text(label),
    );
  }

  final result = await showAdaptiveDialog<bool>(
    context: context,
    builder: (_) => AlertDialog.adaptive(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        action(cancelLabel, false, isDefault: !destructive),
        action(confirmLabel, true, isDefault: destructive ? false : true, isDestructive: destructive),
      ],
    ),
  );
  return result ?? false;
}

/// Says something that needs to be read before going on, with one button.
Future<void> showNotice(BuildContext context, {required String title, required String body, required String okLabel}) {
  final ios = Theme.of(context).platform == TargetPlatform.iOS;
  return showAdaptiveDialog<void>(
    context: context,
    builder: (context) => AlertDialog.adaptive(
      title: Text(title),
      content: Text(body),
      actions: [
        ios
            ? CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => Navigator.pop(context),
                child: Text(okLabel),
              )
            : TextButton(onPressed: () => Navigator.pop(context), child: Text(okLabel)),
      ],
    ),
  );
}

/// Shows a short message at the bottom, optionally with an Undo-style action.
void showMessage(BuildContext context, String message, {String? actionLabel, VoidCallback? onAction}) =>
    showMessageOn(ScaffoldMessenger.of(context), message, actionLabel: actionLabel, onAction: onAction);

/// Like [showMessage], for a messenger captured earlier (e.g. before a
/// sheet or screen closed), so the message appears on the right tab.
void showMessageOn(ScaffoldMessengerState messenger, String message, {String? actionLabel, VoidCallback? onAction}) {
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 4),
      // Undo snackbars should still go away on their own.
      persist: false,
      action: actionLabel == null ? null : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
    ),
  );
}
