// The screens around the main flow: permissions, reminders, laundromats,
// insights, help and the rest.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_laundry_tracker/main.dart';
import 'package:smart_laundry_tracker/models/garment.dart';
import 'package:smart_laundry_tracker/screens/camera_view.dart';
import 'package:smart_laundry_tracker/screens/garment_form_screen.dart';
import 'package:smart_laundry_tracker/screens/feedback_screen.dart';
import 'package:smart_laundry_tracker/screens/help_screen.dart';
import 'package:smart_laundry_tracker/screens/home_shell.dart';
import 'package:smart_laundry_tracker/screens/insights_screen.dart';
import 'package:smart_laundry_tracker/screens/legal_screen.dart';
import 'package:smart_laundry_tracker/services/backup_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smart_laundry_tracker/screens/launch_screen.dart';
import 'package:smart_laundry_tracker/screens/saved_fit_sheet.dart';
import 'package:smart_laundry_tracker/screens/story_screen.dart';
import 'package:smart_laundry_tracker/services/cutout.dart';
import 'package:smart_laundry_tracker/l10n/strings.dart';
import 'package:smart_laundry_tracker/screens/laundromats_screen.dart';
import 'package:smart_laundry_tracker/screens/missing_screen.dart';
import 'package:smart_laundry_tracker/screens/reminders_screen.dart';
import 'package:smart_laundry_tracker/services/insights.dart';
import 'package:smart_laundry_tracker/services/reminders.dart';
import 'package:smart_laundry_tracker/state/wardrobe_state.dart';
import 'package:smart_laundry_tracker/theme/app_icons.dart';

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  final String root;

  _Paths(this.root);

  @override
  Future<String?> getApplicationDocumentsPath() async => root;
}

Future<WardrobeState> _loaded() async {
  final state = WardrobeState(load: false);
  await state.loadFromStorage();
  return state;
}

/// Stands in for the phone's notifications.
class _Phone implements ReminderPhone {
  final bool answer;
  List<Reminder> waiting = [];

  _Phone({this.answer = true});

  @override
  Future<bool> ask() async => answer;

  @override
  Future<bool> allowed() async => answer;

  @override
  Future<void> replace(List<Reminder> reminders) async => waiting = reminders;
}

/// A phone-sized window, so whole screens fit.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Stands in for the phone's camera: turned off for the app, or still
/// starting up (so our camera screen stays).
void _camera(WidgetTester tester, {required bool allowed}) {
  const channel = MethodChannel('plugins.flutter.io/camera');
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    if (allowed) return Completer<Object?>().future;
    if (call.method == 'availableCameras') {
      return [
        {'name': 'back', 'lensFacing': 'back', 'sensorOrientation': 90},
      ];
    }
    throw PlatformException(code: 'CameraAccessDenied', message: 'No');
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'welcome_done_v1': true});
    GoogleFonts.config.allowRuntimeFetching = false;
    GarmentFormScreen.ownCamera = true;
    Reminders.reset(null);
  });

  testWidgets('a cold start shows the launch screen, then the closet', (tester) async {
    _phone(tester);
    final state = WardrobeState(load: false);
    await tester.pumpWidget(FindMyFitApp(state: state));
    await state.loadFromStorage();
    await tester.pump();
    expect(find.byType(LaunchScreen), findsOneWidget);
    expect(find.text('Every piece, accounted for.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(LaunchScreen), findsNothing);
    expect(find.text('Start your closet'), findsOneWidget);
  });

  testWidgets('the camera is explained once, before the phone asks', (tester) async {
    _phone(tester);
    _camera(tester, allowed: true);
    final state = await _loaded();
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.add));
    await tester.pumpAndSettle();
    expect(find.text('Snap your clothes'), findsOneWidget);
    expect(find.byType(CameraView), findsNothing, reason: 'the alert comes with the camera, so not yet');

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.byType(CameraView), findsOneWidget);
    expect((await _loaded()).cameraExplained, isTrue);
  });

  testWidgets('with the camera turned off, it says how to turn it on or pick photos', (tester) async {
    _phone(tester);
    _camera(tester, allowed: false);
    final state = await _loaded()
      ..setCameraExplained();
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.add));
    await tester.pumpAndSettle();
    expect(find.text('Camera is off'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
    expect(find.text('Choose photos').hitTestable(), findsOneWidget);

    // Closing it with nothing added leaves Add.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(GarmentFormScreen), findsNothing);
  });

  testWidgets('the phone’s own camera being turned off says the same', (tester) async {
    _phone(tester);
    GarmentFormScreen.ownCamera = false;
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(picker, (_) async => throw PlatformException(code: 'camera_access_denied'));
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
    final state = await _loaded();
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.add));
    await tester.pumpAndSettle();
    expect(find.text('Camera is off'), findsOneWidget);
  });

  testWidgets('a photo with no piece in it offers a retake, or to use it as is', (tester) async {
    _phone(tester);
    _camera(tester, allowed: true);
    final root = Directory.systemTemp.createTempSync('fmf');
    addTearDown(() => root.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Paths(root.path);
    Cutout.finder = (_) async => [];
    addTearDown(() => Cutout.finder = Cutout.platformFinder);

    final state = await _loaded()
      ..setCameraExplained();
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.add));
    await tester.pumpAndSettle();
    final photo = img.encodeJpg(img.Image(width: 40, height: 40));
    final onPhoto = tester.widget<CameraView>(find.byType(CameraView)).onPhoto;
    await tester.runAsync(() async {
      onPhoto(XFile.fromData(photo));
      for (var i = 0; i < 600 && find.text('No piece found').evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 30));
        await tester.pump();
      }
    });
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('No piece found'), findsOneWidget);
    expect(find.text('Name'), findsNothing, reason: 'the photo comes first');

    await tester.tap(find.text('Use as is'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('No piece found'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Plain tee');
    await tester.runAsync(() async {
      await tester.tap(find.text('Add'));
      for (var i = 0; i < 600 && state.garments.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump(const Duration(seconds: 1));
    expect(state.garments.single.name, 'Plain tee');
    expect(state.garments.single.category, GarmentCategory.tops);
    await tester.pumpAndSettle();
  });

  testWidgets('a saved fit is previewed as a story, then saved to Photos', (tester) async {
    _phone(tester);
    final saved = <int>[];
    final real = StoryScreen.saveToPhotos;
    StoryScreen.saveToPhotos = (png) async => saved.add(png.length);
    addTearDown(() => StoryScreen.saveToPhotos = real);
    final state = await _loaded();
    final top = state.addGarment(name: 'Shirt', category: GarmentCategory.tops);
    final jeans = state.addGarment(name: 'Jeans', category: GarmentCategory.bottoms);
    state.toggleFit([top.id, jeans.id]);
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    SavedFitSheet.show(tester.element(find.byType(AppTabBar)), state.fits.single, onShow: () {});
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.text('Share fit'), findsOneWidget);
    expect(find.text('My fit'), findsOneWidget);
    expect(find.text('Shirt  ·  Jeans'), findsOneWidget);

    await tester.tap(find.byTooltip('Save to Photos'));
    await tester.pump();
    await tester.runAsync(() async {
      for (var i = 0; i < 1000 && saved.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump(const Duration(milliseconds: 500));
    expect(saved.single, greaterThan(1000));
    expect(find.text('Saved to Photos'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  group('reminders', () {
    test('are set for loads still out, and dropped once they are back', () async {
      final state = await _loaded();
      final tee = state.addGarment(name: 'Tee', category: GarmentCategory.tops);
      final load = state.sendToLaundry(garmentIds: [tee.id], laundromatName: 'Sparkle');
      final s = S.forLanguage('en');
      final now = load.createdAt;
      expect(Reminders.plan(state, s, now), isEmpty, reason: 'off until turned on');

      state.setReminders(pickUp: true, missing: true, days: 3);
      final due = Reminders.plan(state, s, now).single;
      expect(due.title, 'Ready to pick up?');
      expect(due.body, 'Load 1 has been at Sparkle for 3 days. Check what comes back.');
      final day = now.add(const Duration(days: 3));
      expect((due.at.year, due.at.month, due.at.day), (day.year, day.month, day.day));
      expect(due.at.hour, inInclusiveRange(9, 20), reason: 'never at night');
      expect(Reminders.plan(state, s, now.add(const Duration(days: 5))), isEmpty, reason: 'its time has passed');

      // Checked, and the tee isn't there: the next day, ask about it.
      state.finishReturn(load.id);
      final gone = Reminders.plan(state, s, now).single;
      expect(gone.title, '1 piece missing');
      expect(gone.body, 'Tee didn’t come back from Load 1. Ask the laundromat?');
      expect(gone.opens, 'missing');

      state.markFound(tee.id);
      expect(Reminders.plan(state, s, now), isEmpty);
    });

    test('a full hamper is mentioned in the evening', () async {
      final state = await _loaded()
        ..setReminders(hamper: true);
      for (var i = 0; i < 9; i++) {
        state.addGarment(name: 'Tee $i', category: GarmentCategory.tops, status: GarmentStatus.dirtyHamper);
      }
      final s = S.forLanguage('id'), now = DateTime.now();
      expect(Reminders.plan(state, s, now), isEmpty);
      state.addGarment(name: 'Tee 9', category: GarmentCategory.tops, status: GarmentStatus.dirtyHamper);
      final r = Reminders.plan(state, s, now).single;
      expect(r.at.hour, 18);
      expect(r.body, '10 pakaian menunggu di keranjang.');
    });

    testWidgets('are offered once after the first drop-off', (tester) async {
      _phone(tester);
      final phone = _Phone();
      Reminders.reset(phone);
      final state = await _loaded();
      state.addGarment(name: 'Tee', category: GarmentCategory.tops, status: GarmentStatus.dirtyHamper);
      await tester.pumpWidget(FindMyFitApp(state: state));
      await tester.pumpAndSettle();
      tester.state<HomeShellState>(find.byType(HomeShell)).goTo(HomeShellState.hamperTab);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drop off 1 item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drop off 1 item').last);
      await tester.pumpAndSettle();
      expect(find.byType(ReminderOffer), findsOneWidget);
      expect(phone.waiting, isEmpty);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderOffer), findsNothing);
      expect(state.pickUpReminders && state.missingReminders, isTrue);
      expect(phone.waiting.single.title, 'Ready to pick up?');
      expect((await _loaded()).remindersOffered, isTrue);
    });

    testWidgets('stay off when the phone says no, and say where to change it', (tester) async {
      _phone(tester);
      Reminders.reset(_Phone(answer: false));
      final state = await _loaded();
      await tester.pumpWidget(FindMyFitApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.settings));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pick-up reminders'));
      await tester.pumpAndSettle();
      expect(state.pickUpReminders, isFalse);
      expect(find.text('Notifications are off for FindMyFit'), findsOneWidget);
    });

    testWidgets('open what they are about', (tester) async {
      _phone(tester);
      final state = await _loaded();
      await tester.pumpWidget(FindMyFitApp(state: state));
      await tester.pumpAndSettle();
      Reminders.opened.value = 'missing';
      await tester.pumpAndSettle();
      expect(find.byType(MissingScreen), findsOneWidget);
      expect(Reminders.opened.value, isNull);
    });
  });

  testWidgets('laundromats show their loads and what they lost, and can be renamed', (tester) async {
    _phone(tester);
    final state = await _loaded();
    final tee = state.addGarment(name: 'Tee', category: GarmentCategory.tops);
    final load = state.sendToLaundry(garmentIds: [tee.id], laundromatName: 'Sparkle');
    state.finishReturn(load.id);
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(AppTabBar))).push(MaterialPageRoute<void>(builder: (_) => const LaundromatsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('1 load · 1 missing'), findsOneWidget);

    await tester.tap(find.text('Sparkle'));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsNothing, reason: 'it has loads');
    await tester.enterText(find.byType(TextField), 'Sparkle Laundry');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(state.batches.single.laundromatName, 'Sparkle Laundry');

    await tester.tap(find.text('Add laundromat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Kilat');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('No loads yet'), findsOneWidget);
    expect((await _loaded()).recentLaundromats, ['Sparkle Laundry', 'Kilat'], reason: 'offered at the next drop-off');

    await tester.tap(find.text('Kilat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(state.recentLaundromats, ['Sparkle Laundry']);
  });

  testWidgets('the hamper tip shows until something was worn', (tester) async {
    _phone(tester);
    final state = await _loaded();
    state.addGarment(name: 'Tee', category: GarmentCategory.tops);
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    expect(find.text('Wore it?'), findsOneWidget);
    await tester.tap(find.byTooltip('Wore Tee — move to hamper'));
    await tester.pumpAndSettle();
    expect(find.text('Wore it?'), findsNothing);
  });

  testWidgets('the hamper tip can be closed for good', (tester) async {
    _phone(tester);
    final state = await _loaded();
    state.addGarment(name: 'Tee', category: GarmentCategory.tops);
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Wore it?'), findsNothing);
    expect((await _loaded()).showWornTip, isFalse);
  });

  group('insights', () {
    test('count this month, find what is not worn, and follow Undo', () async {
      final now = DateTime.now();
      final old = now.subtract(const Duration(days: 45)).toIso8601String();
      SharedPreferences.setMockInitialValues({
        'welcome_done_v1': true,
        'saved_garments_v1': jsonEncode([
          {'id': 'a', 'name': 'Shirt', 'category': 'tops', 'dateAdded': old},
          {'id': 'b', 'name': 'Loafers', 'category': 'shoes', 'dateAdded': old},
          {'id': 'c', 'name': 'Coat', 'category': 'outerwear', 'dateAdded': old, 'wearCount': 1, 'lastWornAt': old},
        ]),
      });
      final state = await _loaded();
      expect(state.wears.single.id, 'c', reason: 'from before the log: only the last time is known');

      state.markWorn('b');
      state.markWorn('b');
      final before = state.markWorn('a')!;
      var i = Insights.of(state, now);
      expect(i.wears, 3);
      expect([for (final (g, n) in i.mostWorn) '${g.name} $n'], ['Loafers 2', 'Shirt 1']);
      expect(i.byKind.first, (GarmentCategory.shoes, 2));
      expect(i.quiet.map((g) => g.name), ['Coat']);

      state.undoMarkWorn('a', before);
      i = Insights.of(state, now);
      expect(i.wears, 2);
      expect(i.quiet.map((g) => g.name), containsAll(['Coat', 'Shirt']));

      // Kept across restarts and in backups.
      await pumpEventQueue();
      expect((await _loaded()).wears, hasLength(3));
      final copy = await _loaded()
        ..restoreBackup(jsonDecode(jsonEncode(state.toBackup())) as Map<String, dynamic>);
      expect(copy.wears, state.wears);
    });

    testWidgets('open from Settings', (tester) async {
      _phone(tester);
      final state = await _loaded();
      final tee = state.addGarment(name: 'Tee', category: GarmentCategory.tops);
      await tester.pumpWidget(FindMyFitApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(AppIcons.settings));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Insights'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing to show yet'), findsOneWidget);
      state.markWorn(tee.id);
      await tester.pumpAndSettle();
      expect(find.text('Most worn'), findsOneWidget);
      expect(find.text('1×'), findsOneWidget);
    });
  });

  testWidgets('a file that is not a backup says so, and changes nothing', (tester) async {
    _phone(tester);
    final real = BackupService.pickFile;
    BackupService.pickFile = () async => utf8.encode('{"something": "else"}');
    addTearDown(() => BackupService.pickFile = real);
    final state = await _loaded();
    state.addGarment(name: 'Tee', category: GarmentCategory.tops);
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.settings));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Import backup'), 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import backup'));
    await tester.pumpAndSettle();
    expect(find.text('Can’t read this backup'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Can’t read this backup'), findsNothing);
    expect(state.garments.single.name, 'Tee');
  });

  testWidgets('help can be searched, and leads to feedback that is handed to the phone', (tester) async {
    _phone(tester);
    ShareParams? note;
    final real = FeedbackScreen.send;
    FeedbackScreen.send = (n) async {
      note = n;
      return true;
    };
    addTearDown(() => FeedbackScreen.send = real);
    final state = await _loaded();
    await tester.pumpWidget(FindMyFitApp(state: state));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(AppTabBar))).push(MaterialPageRoute<void>(builder: (_) => const HelpScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'new phone');
    await tester.pumpAndSettle();
    expect(find.text('Are my photos uploaded?'), findsNothing);
    await tester.tap(find.text('How do I move to a new phone?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('tap Export backup'), findsOneWidget);

    await tester.tap(find.text('Send feedback'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(note, isNull, reason: 'nothing written yet');
    await tester.tap(find.text('Problem'));
    await tester.enterText(find.byType(TextField), 'It is too good');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(note!.text, 'FindMyFit: Problem\n\nIt is too good');
    expect(find.byType(FeedbackScreen), findsNothing);
    expect(find.text('Thanks for the note'), findsOneWidget);
  });

  for (final lang in ['en', 'id']) {
    testWidgets('every new page fits a small phone with large text ($lang)', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Reminders.reset(_Phone(answer: false));
      final state = await _loaded()
        ..setLanguage(lang)
        ..setReminders(pickUp: true);
      final top = state.addGarment(name: 'Oversized vintage denim jacket', category: GarmentCategory.outerwear);
      final jeans = state.addGarment(name: 'Wide leg pleated trousers', category: GarmentCategory.bottoms);
      state.toggleFit([top.id, jeans.id]);
      state.markWorn(jeans.id);
      final load = state.sendToLaundry(garmentIds: [jeans.id], laundromatName: 'Sparkle Clean Laundromat');
      await tester.pumpWidget(FindMyFitApp(state: state));
      await tester.pumpAndSettle();
      final pages = <String, Widget>{
        'Launch': const LaunchScreen(),
        'Insights': const InsightsScreen(),
        'Reminders': const RemindersScreen(),
        'Offer': ReminderOffer(load: load),
        'Laundromats': const LaundromatsScreen(),
        'Help': const HelpScreen(),
        'Feedback': const FeedbackScreen(),
        'Privacy': const LegalScreen(privacy: true),
        'Terms': const LegalScreen(privacy: false),
        'Story': StoryScreen(fit: state.fits.single, pieces: [top, jeans]),
      };
      for (final MapEntry(key: name, value: page) in pages.entries) {
        final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
        navigator.push(MaterialPageRoute<void>(builder: (_) => page));
        await tester.pumpAndSettle();
        final error = tester.takeException();
        if (error != null) fail('$name ($lang): ${error is FlutterError ? error.toStringDeep() : error}');
        navigator.pop();
        await tester.pumpAndSettle();
      }
    });
  }
}
