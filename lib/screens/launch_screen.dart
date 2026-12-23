import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/app_theme.dart';

/// The first thing you see: the mark, the name and a line under it.
///
/// The phone itself shows only the mark while the app starts
/// (LaunchScreen.storyboard, launch_background.xml), at this same size and
/// place, so the words simply appear under it.
class LaunchScreen extends StatelessWidget {
  const LaunchScreen({super.key});

  static const markSize = 148.0;

  /// How far above the middle the mark's centre sits, where the eye rests.
  static const lift = 70.0;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final middle = box.maxHeight / 2 - lift;
          return Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: middle - markSize / 2,
                child: Center(
                  child: Image.asset(
                    dark ? 'assets/brand/logo_mark_dark.png' : 'assets/brand/logo_mark.png',
                    width: markSize,
                    height: markSize,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: middle + markSize / 2 + 6,
                child: Column(
                  children: [
                    Text(
                      'FindMyFit',
                      style: context.text.displaySmall?.copyWith(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      S.of(context).tagline,
                      textAlign: TextAlign.center,
                      style: context.text.titleMedium?.copyWith(
                        color: context.palette.secondaryText,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
