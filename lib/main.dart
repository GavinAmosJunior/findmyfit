import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/strings.dart';
import 'screens/home_shell.dart';
import 'screens/launch_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/image_store.dart';
import 'services/reminders.dart';
import 'state/app_scope.dart';
import 'state/wardrobe_state.dart';
import 'theme/app_theme.dart';
import 'widgets/mobile_frame.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(FindMyFitApp(state: WardrobeState()));
}

class FindMyFitApp extends StatefulWidget {
  final WardrobeState state;

  const FindMyFitApp({super.key, required this.state});

  @override
  State<FindMyFitApp> createState() => _FindMyFitAppState();
}

class _FindMyFitAppState extends State<FindMyFitApp> {
  bool _cleaned = false;

  // On a cold start the launch screen stays just long enough to be read.
  late bool _launching = !widget.state.isLoaded;
  Timer? _launch;

  @override
  void initState() {
    super.initState();
    if (_launching) {
      _launch = Timer(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _launching = false);
      });
    }
    widget.state.addListener(_cleanUpPhotosOnce);
    widget.state.addListener(_syncReminders);
  }

  void _syncReminders() {
    if (widget.state.isLoaded) Reminders.sync(widget.state);
  }

  // Once data has loaded, delete photo files left behind by deleted clothes.
  void _cleanUpPhotosOnce() {
    if (_cleaned || !widget.state.isLoaded) return;
    _cleaned = true;
    ImageStore.deleteUnused(widget.state.garments.map((g) => g.imageUrl).whereType<String>().toSet());
  }

  @override
  void dispose() {
    _launch?.cancel();
    widget.state.removeListener(_cleanUpPhotosOnce);
    widget.state.removeListener(_syncReminders);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final lang = widget.state.language;
          return MaterialApp(
            title: 'FindMyFit',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: switch (widget.state.appearance) {
              'light' => ThemeMode.light,
              'dark' => ThemeMode.dark,
              _ => ThemeMode.system,
            },
            locale: lang == 'system' ? null : Locale(lang),
            supportedLocales: S.supported,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            scrollBehavior: const _AppScrollBehavior(),
            builder: (context, child) => MobileFrame(child: child!),
            // New here: the welcome first. It fades into the app when done.
            // The page's own color sits behind the fade; over black, both
            // half-faded screens would flash gray.
            home: Builder(
              builder: (context) => ColoredBox(
                color: Theme.of(context).colorScheme.surface,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 450),
                  child: _launching || !widget.state.isLoaded
                      ? const LaunchScreen(key: ValueKey('launch'))
                      : widget.state.welcomeDone
                      ? HomeShell(key: homeShellKey)
                      : const WelcomeScreen(key: ValueKey('welcome')),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Lists bounce at the edges, as on iPhone, instead of Android's stretch.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}
