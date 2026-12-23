import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// A whole screen that says one thing: a picture, a title, a line, and
/// what to do next at the foot.
///
/// Before one of the phone's own permission alerts, give it only [primary]
/// and call it Continue: Apple asks for one button that leads to the alert
/// (privacy.md › Requesting permission).
class Explainer extends StatelessWidget {
  final Widget art;
  final String title;
  final String body;

  /// Shown between the text and the buttons.
  final Widget? extra;
  final String primary;
  final VoidCallback onPrimary;
  final String? secondary;
  final VoidCallback? onSecondary;

  /// Adds a close button at the top.
  final VoidCallback? onClose;
  final String? closeLabel;

  const Explainer({
    super.key,
    required this.art,
    required this.title,
    required this.body,
    this.extra,
    required this.primary,
    required this.onPrimary,
    this.secondary,
    this.onSecondary,
    this.onClose,
    this.closeLabel,
  });

  /// An icon on a gray disc, the usual picture.
  static Widget disc(BuildContext context, IconData icon) => Container(
    width: 96,
    height: 96,
    decoration: BoxDecoration(color: context.palette.tile, shape: BoxShape.circle),
    child: Icon(icon, size: 42, color: context.ink),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: onClose == null
                  ? null
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: IconButton(tooltip: closeLabel, onPressed: onClose, icon: const Icon(AppIcons.close)),
                      ),
                    ),
            ),
            // Centred when it fits, scrolling when the text is very large.
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      art,
                      const SizedBox(height: 32),
                      Text(title, textAlign: TextAlign.center, style: context.text.headlineMedium),
                      const SizedBox(height: 12),
                      Text(
                        body,
                        textAlign: TextAlign.center,
                        style: context.text.bodyLarge?.copyWith(color: context.palette.secondaryText),
                      ),
                      if (extra != null) ...[const SizedBox(height: 28), extra!],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 8, 28, 8),
              child: Column(
                children: [
                  SizedBox(width: double.infinity, child: FilledButton(onPressed: onPrimary, child: Text(primary))),
                  if (secondary != null) ...[
                    const SizedBox(height: 6),
                    TextButton(onPressed: onSecondary, child: Text(secondary!)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
