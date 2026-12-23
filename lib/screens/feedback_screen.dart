import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/strings.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/pill.dart';

/// Write a note, add a screenshot if it helps, and send it with the app
/// of your choice. The app has no server, so nothing goes out by itself.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const FeedbackScreen()),
  );

  /// Hands the note to the phone's share sheet. Returns whether it was
  /// sent. Swappable, since tests have no share sheet.
  @visibleForTesting
  static Future<bool> Function(ShareParams note) send = (note) async =>
      (await SharePlus.instance.share(note)).status != ShareResultStatus.dismissed;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _text = TextEditingController();
  int _kind = 0;
  XFile? _shot;
  Uint8List? _shotBytes;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _addShot() async {
    try {
      final shot = await ImagePicker().pickImage(source: ImageSource.gallery);
      final bytes = await shot?.readAsBytes();
      if (bytes != null && mounted) {
        setState(() {
          _shot = shot;
          _shotBytes = bytes;
        });
      }
    } catch (_) {
      if (mounted) showMessage(context, S.of(context).photoError);
    }
  }

  Future<void> _send() async {
    final s = S.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      final subject = 'FindMyFit: ${s.feedbackKinds[_kind]}';
      final sent = await FeedbackScreen.send(
        ShareParams(
          text: '$subject\n\n${_text.text.trim()}',
          subject: subject,
          files: _shot == null ? null : [_shot!],
        ),
      );
      if (!sent || !navigator.mounted) return;
      navigator.pop();
      showMessageOn(messenger, s.feedbackThanks);
    } catch (_) {
      if (mounted) showMessage(context, s.feedbackFailed);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Closing with something written asks first.
  Future<void> _close() async {
    final s = S.of(context);
    if (_text.text.trim().isNotEmpty) {
      final discard = await confirmAction(
        context,
        title: s.discardFeedbackTitle,
        confirmLabel: s.discard,
        cancelLabel: s.keepEditing,
        destructive: true,
      );
      if (!discard || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final quiet = context.text.bodyMedium?.copyWith(color: context.palette.secondaryText);
    final ready = _text.text.trim().isNotEmpty && !_sending;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(tooltip: s.close, icon: const Icon(AppIcons.close), onPressed: _close),
          title: Text(s.sendFeedback),
          actions: [
            TextButton(
              onPressed: ready ? _send : null,
              child: Text(s.send, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, label) in s.feedbackKinds.indexed)
                  Pill(label: label, selected: _kind == i, onTap: () => setState(() => _kind = i)),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _text,
              minLines: 7,
              maxLines: 14,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: s.feedbackHint),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Semantics(
                  button: true,
                  label: s.addScreenshot,
                  excludeSemantics: true,
                  child: Material(
                    color: context.palette.tile,
                    borderRadius: BorderRadius.circular(12),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _addShot,
                      child: SizedBox(
                        width: 72,
                        height: 96,
                        child: _shotBytes == null
                            ? Icon(AppIcons.addPhoto, color: context.palette.secondaryText)
                            : Image.memory(_shotBytes!, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(s.addScreenshot, style: quiet)),
                if (_shotBytes != null)
                  IconButton(
                    tooltip: s.delete,
                    onPressed: () => setState(() {
                      _shot = null;
                      _shotBytes = null;
                    }),
                    icon: Icon(AppIcons.delete, color: context.palette.secondaryText),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(s.feedbackFooter, style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}
