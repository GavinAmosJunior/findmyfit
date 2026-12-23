// The screens around the main flow: permissions, reminders, laundromats,
// insights, help and the rest.
import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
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
import 'package:smart_laundry_tracker/screens/home_shell.dart';
import 'package:smart_laundry_tracker/screens/launch_screen.dart';
import 'package:smart_laundry_tracker/screens/saved_fit_sheet.dart';
import 'package:smart_laundry_tracker/screens/story_screen.dart';
import 'package:smart_laundry_tracker/services/cutout.dart';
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
      for (var i = 0; i < 100 && find.text('No piece found').evaluate().isEmpty; i++) {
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
      await Future<void>.delayed(const Duration(milliseconds: 200));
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
      for (var i = 0; i < 100 && saved.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump(const Duration(milliseconds: 500));
    expect(saved.single, greaterThan(1000));
    expect(find.text('Saved to Photos'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
