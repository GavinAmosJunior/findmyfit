// ignore_for_file: invalid_use_of_visible_for_testing_member
// Exports every screen of FindMyFit as iPhone frames, the way a Figma or
// Sketch file is exported: 1206×2622 PNGs (iPhone 16 Pro at 3×) with a
// status bar and home indicator, in light and dark, English and
// Indonesian, plus one overview board per set.
//
//   flutter test tool/screens
//
// Each set is its own small test file, so the four run at the same time.
//
// Out: FindMyFit-Export, in the order to look through it: overview pages,
// UI screens, the same screens as wireframes (PNG and SVG), the app icon
// (from tool/brand/render_test.dart) and a README listing them all.
// Light-EN also writes the README.
// Needs macOS (Apple's SF font from the system).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_laundry_tracker/l10n/strings.dart';
import 'package:smart_laundry_tracker/main.dart';
import 'package:smart_laundry_tracker/models/garment.dart';
import 'package:smart_laundry_tracker/screens/batch_screen.dart';
import 'package:smart_laundry_tracker/screens/category_screen.dart';
import 'package:smart_laundry_tracker/screens/garment_form_screen.dart';
import 'package:smart_laundry_tracker/screens/garment_sheet.dart';
import 'package:smart_laundry_tracker/screens/home_shell.dart';
import 'package:smart_laundry_tracker/screens/missing_screen.dart';
import 'package:smart_laundry_tracker/screens/saved_fit_sheet.dart';
import 'package:smart_laundry_tracker/screens/settings_screen.dart';
import 'package:smart_laundry_tracker/services/samples.dart';
import 'package:smart_laundry_tracker/state/wardrobe_state.dart';
import 'package:smart_laundry_tracker/theme/app_icons.dart';
import 'package:smart_laundry_tracker/theme/app_theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'mockups.dart';
import 'wireframe.dart';

const phoneScreen = Size(402, 874);
const _out = 'FindMyFit-Export';

Future<void> loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  await (FontLoader(family)..addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)))).load();
}

/// The iPhone's status bar and home indicator, drawn over a screen.
class PhoneChrome extends StatelessWidget {
  final bool dark;

  const PhoneChrome({super.key, required this.dark});

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : Colors.black;
    final text = TextStyle(fontFamily: 'CupertinoSystemText', fontSize: 17, fontWeight: FontWeight.w600, color: ink, letterSpacing: -0.4);
    Widget bar(double h) => Container(width: 3, height: h, margin: const EdgeInsets.only(left: 1.5), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(1)));
    return Stack(
      children: [
        Positioned(left: 0, width: 140, top: 19, child: Center(child: Text('9:41', style: text))),
        Positioned(
          left: (phoneScreen.width - 125) / 2,
          top: 11,
          child: Container(width: 125, height: 37, decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20))),
        ),
        Positioned(
          right: 26,
          top: 23,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              bar(4), bar(6), bar(8.5), bar(11),
              const SizedBox(width: 6),
              Icon(Icons.wifi_rounded, size: 17, color: ink),
              const SizedBox(width: 6),
              Container(
                width: 25,
                height: 12,
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(border: Border.all(color: ink.withValues(alpha: 0.4)), borderRadius: BorderRadius.circular(3.5)),
                child: Container(decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(2))),
              ),
            ],
          ),
        ),
        Positioned(
          left: (phoneScreen.width - 139) / 2,
          bottom: 8,
          child: Container(width: 139, height: 5, decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(3))),
        ),
      ],
    );
  }
}

/// File names in plain letters, so they survive a zip on any computer.
String _file(String label) => label.replaceAll(' · ', ' - ').replaceAll('’', "'");

/// All screens of one set on a canvas, labelled, like a Figma page.
class _Board extends StatelessWidget {
  final String title;
  final List<(String, Uint8List)> shots;
  final bool dark;

  const _Board({required this.title, required this.shots, required this.dark});

  static const columns = 8, frame = 201.0, gap = 40.0;

  @override
  Widget build(BuildContext context) {
    final canvas = dark ? const Color(0xFF1E1E1E) : const Color(0xFFF0F0F2);
    final ink = dark ? Colors.white : const Color(0xFF1D1D1F);
    final sub = dark ? const Color(0xFF9A9AA0) : const Color(0xFF6E6E73);
    return Container(
      color: canvas,
      padding: const EdgeInsets.all(64),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('FindMyFit', style: TextStyle(fontFamily: 'CupertinoSystemDisplay', fontSize: 40, fontWeight: FontWeight.w700, color: ink, letterSpacing: -1)),
          const SizedBox(height: 6),
          Text(title, style: TextStyle(fontFamily: 'CupertinoSystemText', fontSize: 18, color: sub)),
          const SizedBox(height: 40),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (name, png) in shots)
                SizedBox(
                  width: frame,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: TextStyle(fontFamily: 'CupertinoSystemText', fontSize: 11, fontWeight: FontWeight.w600, color: sub)),
                      const SizedBox(height: 8),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.5 : 0.10), blurRadius: 24, offset: const Offset(0, 8))],
                        ),
                        child: ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.memory(png, width: frame)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

void exportSet({required String lang, required bool dark}) {
  testWidgets('export screens', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    GoogleFonts.config.allowRuntimeFetching = false;
    GarmentFormScreen.ownCamera = false;
    Samples.store = (bytes) async => 'data:image/png;base64,${base64Encode(bytes)}';
    await tester.runAsync(() async {
      // Apple's system font, as the app uses on iPhone, and the icons.
      for (final f in ['CupertinoSystemText', 'CupertinoSystemDisplay', '.SF UI Text', '.SF UI Display']) {
        await loadFont(f, '/System/Library/Fonts/SFNS.ttf');
      }
      await loadFont('PhosphorRegular', 'assets/fonts/Phosphor-Regular.ttf');
      await loadFont('PhosphorFill', 'assets/fonts/Phosphor-Fill.ttf');
      await loadFont('PhosphorBold', 'assets/fonts/Phosphor-Bold.ttf');
      await loadFont('MaterialIcons', '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    });
    tester.view.physicalSize = phoneScreen * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
    tester.view.viewPadding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
    addTearDown(tester.view.reset);

    {
      final set = '${dark ? 'Dark' : 'Light'} · ${lang == 'en' ? 'English' : 'Indonesian'}';
      final language = lang == 'en' ? 'English' : 'Indonesian';
      final folder = '${dark ? 'Dark' : 'Light'} - $language';
      final dir = Directory('$_out/2 UI screens/$folder')..createSync(recursive: true);
      final real = <(String, Uint8List)>[];
      final shots = <(String, Uint8List)>[];
      final frame = GlobalKey();

      Future<void> settle([int ms = 900]) async {
        for (var i = 0; i < ms ~/ 150; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump(const Duration(milliseconds: 150));
        }
      }

      final built = <(String, Uint8List)>[];
      final wires = Map<Uint8List, (Uint8List, String)>.identity();
      Future<void> shot(String name) async {
        // Pictures decode off the fake clock: give them a moment.
        for (var i = 0; i < 3; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
          await tester.pump(const Duration(milliseconds: 50));
        }
        final boundary = frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final png = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 3);
          return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
        });
        if (!dark) {
          // The same screen as a wireframe, read from its layout.
          final wire = Wireframe.of(boundary);
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder)..scale(3);
          wire.paint(canvas);
          final picture = recorder.endRecording();
          final bytes = await tester.runAsync(() async {
            final image = await picture.toImage((wire.size.width * 3).round(), (wire.size.height * 3).round());
            return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
          });
          wires[png!] = (bytes!, wire.svg(name));
        }
        real.add((name, png!));
        built.add((name, png));
      }

      Future<WardrobeState> start({required bool welcome}) async {
        SharedPreferences.setMockInitialValues({
          'language_v1': lang,
          'appearance_v1': dark ? 'dark' : 'light',
          if (!welcome) 'welcome_done_v1': true,
        });
        final state = WardrobeState(load: false);
        await state.loadFromStorage();
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: Stack(
              textDirection: TextDirection.ltr,
              children: [
                FindMyFitApp(state: state),
                Positioned.fill(child: IgnorePointer(child: Directionality(textDirection: TextDirection.ltr, child: PhoneChrome(dark: dark)))),
              ],
            ),
          ),
        );
        await settle();
        return state;
      }

      // ------------------------------------------------ onboarding
      var state = await start(welcome: true);
      S s() => S.of(tester.element(find.byType(Scaffold).first));
      await settle(1200);
      await shot('Welcome · Hello');
      final s0 = s();
      for (final (i, title) in [s0.stepAddTitle, s0.stepFitTitle, s0.stepWearTitle, s0.stepCheckTitle].indexed) {
        await tester.tap(find.text(s0.continueLabel));
        // Each film at a telling moment.
        await settle([2600, 1700, 2600, 3000][i]);
        await shot('Welcome · $title');
      }
      await tester.tap(find.text(s0.continueLabel));
      await settle(900);
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(600);
      await shot('Welcome · Your name');
      await tester.tap(find.text(s0.continueLabel));
      await settle(1200);
      await shot('Welcome · Try sample clothes');
      await tester.runAsync(() async {
        await tester.tap(find.text(s0.useSamples));
        for (var i = 0; i < 100 && !state.welcomeDone; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
      await settle(6000); // the note passes

      // ------------------------------------------------ closet
      final s1 = s();
      final home = find.byType(AppTabBar, skipOffstage: false);
      BuildContext ctx() => tester.element(home);
      Garment named(String asset) => state.garments.firstWhere((g) => g.name == Samples.name(asset, s1));
      final shell = tester.state<HomeShellState>(find.byType(HomeShell));
      Future<void> back() async {
        Navigator.of(ctx()).popUntil((r) => r.isFirst);
        await settle(700);
      }

      await shot('Closet · Grid');
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -500));
      await settle(900);
      await shot('Closet · Grid, scrolled');
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 700));
      await settle(900);
      final segments = find.byWidgetPredicate((w) => w.runtimeType.toString().startsWith('CupertinoSlidingSegmentedControl'));
      await tester.tap(find.descendant(of: segments, matching: find.text(s1.viewWardrobe)));
      await settle(2500);
      await shot('Closet · Wardrobe');
      await tester.tap(find.descendant(of: segments, matching: find.text(s1.viewGrid)));
      await settle(1200);
      CategoryScreen.open(ctx(), GarmentCategory.tops, Rect.zero);
      await settle(1200);
      await shot('Closet · Category');
      await back();
      await tester.tap(find.byIcon(AppIcons.search));
      await settle(600);
      await tester.enterText(find.byType(TextField).first, lang == 'en' ? 'jeans' : 'jeans');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(800);
      await shot('Closet · Search');
      await tester.tap(find.byIcon(AppIcons.close));
      await settle(800);
      await tester.tap(find.byIcon(AppIcons.sort));
      await settle(800);
      await shot('Closet · Sort');
      await tester.tapAt(const Offset(30, 400));
      await settle(800);
      GarmentSheet.show(ctx(), named('shirt').id);
      await settle(1200);
      await shot('Piece · Details');
      await back();
      GarmentFormScreen.openEdit(ctx(), named('shirt'));
      await settle(1500);
      await shot('Piece · Edit');
      await back();
      // On a phone, Add opens straight onto the live camera, which can't
      // run here: show the form as it is without one.
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      GarmentFormScreen.openAdd(ctx());
      await settle(1500);
      await shot('Piece · Add');
      await back();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await settle(300);

      // ------------------------------------------------ fits
      state.toggleFit([named('shirt').id, named('denims').id, named('loafers').id, named('glasses').id, named('watch').id]);
      state.toggleFit([named('floral').id, named('blackjeans').id, named('loafers').id]);
      shell.goTo(HomeShellState.fitsTab);
      await settle(1500);
      await shot('Fits · Fit Shuffle');
      await tester.tap(find.byIcon(AppIcons.rails));
      await settle(1200);
      await shot('Fits · Choose rails');
      await back();
      await tester.tap(find.byTooltip(s1.savedFits));
      await settle(1200);
      await shot('Fits · Saved fits');
      await back();
      SavedFitSheet.show(ctx(), state.fits.last, onShow: () {});
      await settle(1500);
      await shot('Fits · Saved fit');
      await back();

      // ------------------------------------------------ hamper
      shell.goTo(HomeShellState.hamperTab);
      await settle(1200);
      await shot('Hamper · Hamper');
      await tester.tap(find.byIcon(AppIcons.laundryFill).first);
      await settle(1200);
      await shot('Hamper · Drop off');
      await back();

      // ------------------------------------------------ laundry
      shell.goTo(HomeShellState.laundryTab);
      await settle(1200);
      await shot('Laundry · At the laundry');
      final load = state.activeBatches.first;
      BatchScreen.open(ctx(), load.id);
      await settle(1200);
      await tester.tap(find.descendant(of: find.byType(BatchScreen), matching: find.text(Samples.name('blackjeans', s1))));
      await settle(800);
      await shot('Laundry · Check a load');
      await back();
      // One piece didn't come back; another was given up on.
      final missing = named('blackjeans')..status = GarmentStatus.missing;
      state.updateGarment(missing);
      final lost = named('jorts')..status = GarmentStatus.lost;
      state.updateGarment(lost);
      MissingScreen.open(ctx());
      await settle(1200);
      await shot('Laundry · Missing');
      await back();

      // ------------------------------------------------ settings
      shell.goTo(HomeShellState.closetTab);
      await settle(800);
      Navigator.of(ctx()).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
      await settle(1200);
      await shot('Settings · Top');
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await settle(1000);
      await shot('Settings · Bottom');
      await back();

      // ------------------------------------------------ empty states
      state = await start(welcome: false);
      final hs = tester.state<HomeShellState>(find.byType(HomeShell));
      await shot('Empty · Closet');
      hs.goTo(HomeShellState.fitsTab);
      await settle(1000);
      await shot('Empty · Fit Shuffle');
      hs.goTo(HomeShellState.hamperTab);
      await settle(1000);
      await shot('Empty · Hamper');
      hs.goTo(HomeShellState.laundryTab);
      await settle(1000);
      await shot('Empty · Laundry');
      MissingScreen.open(tester.element(find.byType(AppTabBar, skipOffstage: false)));
      await settle(1200);
      await shot('Empty · All found');

      // ------------------------------------------------ designed screens
      final designed = <(int, String, Uint8List)>[];
      for (final m in mockups) {
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: Stack(
              textDirection: TextDirection.ltr,
              children: [
                MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: dark ? AppTheme.dark : AppTheme.light,
                  locale: Locale(lang),
                  supportedLocales: S.supported,
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  home: Builder(builder: (_) => m.build(lang == 'id')),
                ),
                Positioned.fill(
                  child: IgnorePointer(child: Directionality(textDirection: TextDirection.ltr, child: PhoneChrome(dark: dark || m.lightChrome))),
                ),
              ],
            ),
          ),
        );
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await settle(600);
        real.clear();
        await shot(m.name);
        designed.add((m.after, m.name, real.single.$2));
      }

      // Built and designed screens together, in the order of the app.
      final wireShots = <(String, Uint8List)>[];
      final ordered = <(String, Uint8List)>[];
      final realOnly = built.take(built.length - designed.length).toList();
      for (var i = 0; i <= realOnly.length; i++) {
        for (final (after, name, png) in designed) {
          if (after == i) ordered.add((name, png));
        }
        if (i < realOnly.length) ordered.add(realOnly[i]);
      }
      for (final (i, (name, png)) in ordered.indexed) {
        final label = '${(i + 1).toString().padLeft(2, '0')} $name';
        File('${dir.path}/${_file(label)}.png').writeAsBytesSync(png);
        shots.add((label, png));
        if (wires[png] case (final wire, final svg)) {
          final at = '$_out/3 Wireframes/$language';
          File('$at/Pictures (PNG)/${_file(label)}.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(wire);
          File('$at/Editable for Figma (SVG)/${_file(label)}.svg')
            ..parent.createSync(recursive: true)
            ..writeAsStringSync(svg);
          wireShots.add((label, wire));
        }
      }
      final drawn = {for (final m in mockups) m.name};
      final index = [for (final (label, _) in shots) '$label  -  ${drawn.contains(label.substring(3)) ? 'Design' : 'Built'}'];

      // ------------------------------------------------ the board
      Future<void> board(String title, List<(String, Uint8List)> shots, String path) async {
      await tester.pumpWidget(const SizedBox());
      final boardKey = GlobalKey();
      tester.view.physicalSize = const Size(64 * 2 + _Board.columns * _Board.frame + (_Board.columns - 1) * _Board.gap, 4400) * 2;
      tester.view.devicePixelRatio = 2;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SingleChildScrollView(
            child: RepaintBoundary(key: boardKey, child: _Board(title: title, shots: shots, dark: dark)),
          ),
        ),
      );
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
      });
      await tester.pump();
      final boardPng = await tester.runAsync(() async {
        final b = boardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await b.toImage(pixelRatio: 2);
        return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      });
      File(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(boardPng!);
      tester.view.physicalSize = phoneScreen * 3;
      tester.view.devicePixelRatio = 3;
      }

      await board('UI screens · $set · ${shots.length} screens', shots, '$_out/1 Overview pages/UI - $folder.png');
      if (wireShots.isNotEmpty) {
        await board('Wireframes · ${lang == 'en' ? 'English' : 'Indonesian'} · ${wireShots.length} screens', wireShots, '$_out/1 Overview pages/Wireframes - $language.png');
      }
      if (lang == 'en' && !dark) {
        File('$_out/README.txt').writeAsStringSync('''
FindMyFit design files

1 Overview pages   All 60 screens on one page. Start here.
2 UI screens       Every screen on its own, light and dark, in English and
                   Indonesian. 1206x2622 (iPhone 16 Pro at 3x).
3 Wireframes       The same screens as wireframes. Pictures to look at, and
                   SVG files that open in Figma or Sketch as editable layers.
4 App icon         Light, dark and tinted, 1024x1024, and the logo on its own.

Built  = drawn by the app's own code.
Design = drawn in the app's style, not built into the app yet.

${index.map(_file).join('\n')}

Not FindMyFit's own: SF Pro font (Apple), Phosphor icons (MIT).
''');
      }
    }
    debugDefaultTargetPlatformOverride = null;
  }, timeout: const Timeout(Duration(minutes: 20)));
}
