// ignore_for_file: invalid_use_of_visible_for_testing_member
// Pictures of the real, running app for a portfolio or a store page:
// 1206×2622 PNGs (iPhone at 3×) with a status bar, in English.
//
//   PORTFOLIO_OUT=<folder> flutter test tool/portfolio
//
// The closet is filled with the app's own sample clothes and a month of
// made-up use, so pages like Insights have something to show.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_laundry_tracker/l10n/strings.dart';
import 'package:smart_laundry_tracker/main.dart';
import 'package:smart_laundry_tracker/models/garment.dart';
import 'package:smart_laundry_tracker/screens/batch_screen.dart';
import 'package:smart_laundry_tracker/screens/garment_form_screen.dart';
import 'package:smart_laundry_tracker/screens/garment_sheet.dart';
import 'package:smart_laundry_tracker/screens/help_screen.dart';
import 'package:smart_laundry_tracker/screens/home_shell.dart';
import 'package:smart_laundry_tracker/screens/insights_screen.dart';
import 'package:smart_laundry_tracker/screens/laundromats_screen.dart';
import 'package:smart_laundry_tracker/screens/launch_screen.dart';
import 'package:smart_laundry_tracker/screens/legal_screen.dart';
import 'package:smart_laundry_tracker/screens/missing_screen.dart';
import 'package:smart_laundry_tracker/screens/reminders_screen.dart';
import 'package:smart_laundry_tracker/screens/saved_fit_sheet.dart';
import 'package:smart_laundry_tracker/screens/settings_screen.dart';
import 'package:smart_laundry_tracker/screens/story_screen.dart';
import 'package:smart_laundry_tracker/services/reminders.dart';
import 'package:smart_laundry_tracker/services/samples.dart';
import 'package:smart_laundry_tracker/state/wardrobe_state.dart';
import 'package:smart_laundry_tracker/theme/app_icons.dart';
import 'package:smart_laundry_tracker/theme/app_theme.dart';

import '../screens/mockups.dart';
import '../screens/render.dart';

/// Reminders allowed, and none really set.
class _Allowed implements ReminderPhone {
  @override
  Future<bool> ask() async => true;

  @override
  Future<bool> allowed() async => true;

  @override
  Future<void> replace(List<Reminder> reminders) async {}
}

void portfolioShots({required bool dark}) {
  testWidgets('portfolio shots', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    GoogleFonts.config.allowRuntimeFetching = false;
    GarmentFormScreen.ownCamera = false;
    Reminders.reset(_Allowed());
    Samples.store = (bytes) async => 'data:image/png;base64,${base64Encode(bytes)}';
    await tester.runAsync(() async {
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

    final root = Platform.environment['PORTFOLIO_OUT'] ?? 'build/portfolio';
    final out = Directory('$root/${dark ? 'Dark' : 'Light'}')..createSync(recursive: true);
    final frame = GlobalKey();
    var number = 0;

    Future<void> settle([int ms = 900]) async {
      for (var i = 0; i < ms ~/ 150; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    Future<void> shot(String name) async {
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      final boundary = frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final png = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 3);
        return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      });
      File('${out.path}/${'${++number}'.padLeft(2, '0')} $name.png').writeAsBytesSync(png!);
    }

    Future<void> show(Widget app, {bool lightChrome = false}) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        RepaintBoundary(
          key: frame,
          child: Stack(
            textDirection: TextDirection.ltr,
            children: [
              app,
              Positioned.fill(
                child: IgnorePointer(
                  child: Directionality(textDirection: TextDirection.ltr, child: PhoneChrome(dark: dark || lightChrome)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    /// A page on its own, in the app's look.
    Widget alone(Widget page) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      supportedLocales: S.supported,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: page,
    );
    Future<void> precache() => tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });

    SharedPreferences.setMockInitialValues({
      'language_v1': 'en',
      'appearance_v1': dark ? 'dark' : 'light',
      'camera_explained_v1': true,
      'worn_tip_done_v1': true,
      'reminders_offered_v1': true,
    });
    final state = WardrobeState(load: false);
    await state.loadFromStorage();

    // ------------------------------------------------- first impression
    await show(alone(const LaunchScreen()));
    await precache();
    await settle(300);
    await shot('Launch');
    await show(FindMyFitApp(state: state));
    await settle(2400);
    await shot('Welcome');
    S s() => S.of(tester.element(find.byType(Scaffold).first));
    final text = s();
    for (final (i, name) in ['Snap your clothes', 'Pick an outfit', null, 'See what comes back'].indexed) {
      await tester.tap(find.text(text.continueLabel));
      await settle([2600, 1700, 2600, 3000][i]);
      if (name != null) await shot('Tour - $name');
    }

    // ------------------------------------------- a month in the closet
    await tester.runAsync(() => Samples.add(state, text));
    state.finishWelcome();
    String id(String name) => state.garments.firstWhere((g) => g.name == name).id;
    final now = DateTime.now();
    DateTime ago(int days) => now.subtract(Duration(days: days));
    final data = jsonDecode(jsonEncode(state.toBackup())) as Map<String, dynamic>;
    // Days ago each piece was worn; all inside this month when it's late
    // enough in the month.
    final worn = <String, List<int>>{
      'Striped shirt': [1, 4, 7, 11, 15, 19],
      'Blue jeans': [1, 5, 9, 13, 17],
      'Brown loafers': [1, 4, 9, 15],
      'Silver watch': [1, 7, 13],
      'Jorts': [3, 12],
      'Floral shirt': [41],
      'Glasses': [36],
      'Black jeans': [2, 16],
    };
    for (final g in (data['garments'] as List).cast<Map<String, dynamic>>()) {
      final days = worn[g['name']]!;
      g['dateAdded'] = ago(60).toIso8601String();
      g['wearCount'] = days.length + 5;
      g['lastWornAt'] = ago(days.first).toIso8601String();
    }
    data['wears'] = [
      for (final MapEntry(key: name, value: days) in worn.entries)
        for (final d in days) {'id': id(name), 'at': ago(d).toIso8601String()},
    ];
    Map<String, dynamic> done(int n, String place, List<String> names, int sent) => {
      'id': 'b$n',
      'batchCode': '#L-${1000 + n}',
      'laundromatName': place,
      'itemIds': [for (final x in names) id(x)],
      'verifiedItemIds': [for (final x in names) id(x)],
      'createdAt': ago(sent).toIso8601String(),
      'isCompleted': true,
      'completedAt': ago(sent - 2).toIso8601String(),
    };
    final out1 = (data['batches'] as List).single as Map<String, dynamic>;
    out1['batchCode'] = '#L-1004';
    out1['createdAt'] = ago(1).toIso8601String();
    data['batches'] = [
      out1,
      done(3, 'Sparkle Laundry', ['Striped shirt', 'Jorts', 'Blue jeans'], 8),
      done(2, 'Corner Laundry', ['Blue jeans', 'Black jeans'], 14),
      done(1, 'Sparkle Laundry', ['Striped shirt', 'Floral shirt'], 20),
    ];
    data['batchCounter'] = 1004;
    state
      ..restoreBackup(data)
      ..setReminders(pickUp: true, missing: true)
      ..toggleFavorite(id('Floral shirt'));
    await settle(1500);

    final home = find.byType(AppTabBar, skipOffstage: false);
    BuildContext ctx() => tester.element(home);
    final shell = tester.state<HomeShellState>(find.byType(HomeShell));
    Future<void> back() async {
      Navigator.of(ctx()).popUntil((r) => r.isFirst);
      await settle(700);
    }

    Future<void> page(String name, Widget screen) async {
      Navigator.of(ctx()).push(MaterialPageRoute<void>(builder: (_) => screen));
      await settle(1200);
      await shot(name);
      await back();
    }

    // -------------------------------------------------------- closet
    await shot('Closet');
    final segments = find.byWidgetPredicate((w) => w.runtimeType.toString().startsWith('CupertinoSlidingSegmentedControl'));
    await tester.tap(find.descendant(of: segments, matching: find.text(text.viewWardrobe)));
    await settle(2500);
    await shot('Wardrobe');
    await tester.tap(find.descendant(of: segments, matching: find.text(text.viewGrid)));
    await settle(1200);
    GarmentSheet.show(ctx(), id('Floral shirt'));
    await settle(1200);
    await shot('Piece');
    await back();
    GarmentFormScreen.openEdit(ctx(), state.garmentById(id('Floral shirt'))!);
    await settle(1500);
    await shot('Edit a piece');
    await back();

    // ---------------------------------------------------------- fits
    state
      ..moveToCloset(id('Jorts'))
      ..setRail(GarmentCategory.shoes, true)
      ..toggleFit([id('Striped shirt'), id('Jorts'), id('Brown loafers')])
      ..toggleFit([id('Striped shirt'), id('Black jeans'), id('Brown loafers'), id('Silver watch')])
      ..toggleFit([id('Floral shirt'), id('Black jeans'), id('Brown loafers')])
      ..toggleFit([id('Floral shirt'), id('Blue jeans'), id('Brown loafers'), id('Glasses'), id('Silver watch')]);
    for (final (i, f) in state.fits.indexed) {
      state.setFitTint(f.id, [1, 0, 2, 4][i]);
    }
    shell.goTo(HomeShellState.fitsTab);
    await settle(1500);
    await shot('Fit Shuffle');
    await tester.tap(find.byTooltip(text.savedFits));
    await settle(1200);
    await shot('Saved fits');
    await back();
    final fit = state.fits.first;
    SavedFitSheet.show(ctx(), fit, onShow: () {});
    await settle(1500);
    await shot('Saved fit');
    await back();
    StoryScreen.open(ctx(), fit, [for (final i in fit.itemIds) state.garmentById(i)!]);
    await settle(1500);
    await shot('Share as a story');
    await back();

    // ------------------------------------------------------- laundry
    state.cancelBatch(state.activeBatches.single.id);
    for (final name in ['Striped shirt', 'Floral shirt', 'Jorts']) {
      state.moveToHamper(id(name));
    }
    shell.goTo(HomeShellState.hamperTab);
    await settle(1200);
    await shot('Hamper');
    await tester.tap(find.byIcon(AppIcons.laundryFill).first);
    await settle(1200);
    await shot('Drop off');
    await back();
    final load = state.sendToLaundry(
      garmentIds: [for (final n in ['Striped shirt', 'Floral shirt', 'Black jeans', 'Jorts']) id(n)],
      laundromatName: 'Sparkle Laundry',
      nickname: 'Weekend wash',
    );
    shell.goTo(HomeShellState.laundryTab);
    await settle(1200);
    await shot('At the laundry');
    for (final n in ['Striped shirt', 'Black jeans', 'Jorts']) {
      state.toggleReceived(load.id, id(n));
    }
    BatchScreen.open(ctx(), load.id);
    await settle(1500);
    await shot('Check what came back');
    await back();
    state.finishReturn(load.id);
    MissingScreen.open(ctx());
    await settle(1200);
    await shot('Missing');
    await back();

    // ------------------------------------------------- the quiet pages
    shell.goTo(HomeShellState.closetTab);
    await settle(600);
    await page('Insights', const InsightsScreen());
    await page('Laundromats', const LaundromatsScreen());
    await page('Reminders', const RemindersScreen());
    await page('Reminder offer', ReminderOffer(load: load));
    await page('Settings', const SettingsScreen());
    await page('Help', const HelpScreen());
    await page('Privacy', const LegalScreen(privacy: true));

    // What a reminder looks like: the Lock Screen is drawn, since only the
    // phone itself can show the real one.
    await show(alone(Builder(builder: (_) => mockups.firstWhere((m) => m.name.startsWith('Notification')).build(false))), lightChrome: true);
    await precache();
    await settle(600);
    await shot('Reminder on the Lock Screen (illustration)');

    debugDefaultTargetPlatformOverride = null;
  }, timeout: const Timeout(Duration(minutes: 5)));
}
