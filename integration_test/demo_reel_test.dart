// Plays three short demos of the real app on a Simulator, for screen
// recordings: the closet, Fit Shuffle, and the laundry round trip. Each
// scene prints "REEL <ms since epoch> <name>" so a recording of the whole
// run can be cut into clips. See tool/demo_reels/record.sh.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_laundry_tracker/main.dart';
import 'package:smart_laundry_tracker/models/garment.dart';
import 'package:smart_laundry_tracker/screens/batch_screen.dart';
import 'package:smart_laundry_tracker/screens/closet_screen.dart';
import 'package:smart_laundry_tracker/screens/home_shell.dart';
import 'package:smart_laundry_tracker/state/wardrobe_state.dart';
import 'package:smart_laundry_tracker/widgets/fit_collage.dart';
import 'package:smart_laundry_tracker/widgets/pressable.dart';

void mark(String name) => debugPrint('REEL ${DateTime.now().millisecondsSinceEpoch} $name');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  // Touches are sent as if from the screen, so the test's own pointer
  // markers aren't drawn into the recording.
  binding.shouldPropagateDevicePointerEvents = true;

  testWidgets('demo reels', (tester) async {
    Future<void> hold(int ms) => Future<void>.delayed(Duration(milliseconds: ms));
    // Closes the sheet that [inSheet] is on, sliding down as a swipe would.
    Future<void> closeSheet(Finder inSheet, [int after = 900]) async {
      Navigator.of(tester.element(inSheet.last)).pop();
      await hold(after);
    }

    var pointer = 100;
    void send(PointerEvent e) => binding.handlePointerEventForSource(e, source: TestBindingEventSource.device);
    Future<void> tap(Finder f, [int after = 900]) async {
      final at = tester.getCenter(f.first);
      final id = pointer++;
      send(PointerDownEvent(pointer: id, position: at));
      await hold(70);
      send(PointerUpEvent(pointer: id, position: at));
      await hold(after);
    }

    // A finger drag that eases to a stop before lifting, so nothing flings.
    Future<void> drag(Finder f, Offset by, {int ms = 900, int after = 700}) async {
      final from = tester.getCenter(f.first);
      final id = pointer++;
      send(PointerDownEvent(pointer: id, position: from));
      const step = 16;
      var last = from;
      for (var t = step; t <= ms; t += step) {
        final k = Curves.easeInOut.transform(t / ms);
        final p = from + by * k;
        send(PointerMoveEvent(pointer: id, position: p, delta: p - last));
        last = p;
        await hold(step);
      }
      await hold(120);
      send(PointerUpEvent(pointer: id, position: last));
      await hold(after);
    }

    // A fresh start: welcome, no name ("My Closet"), the sample clothes.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    final state = WardrobeState(load: false);
    await state.loadFromStorage();
    // The recording goes straight through, without the one-time offers.
    state
      ..setCameraExplained()
      ..closeWornTip()
      ..setRemindersOffered();
    await tester.pumpWidget(FindMyFitApp(state: state));
    await hold(1500);
    await tap(find.text('Skip'), 1200);
    FocusManager.instance.primaryFocus?.unfocus();
    await hold(600);
    await tap(find.text('Continue'), 1200);
    await tap(find.text('Use sample clothes'), 6500); // let the note go
    expect(state.garments, isNotEmpty);
    // Everything home and clean to begin with, so there's plenty to
    // shuffle, and the clothes go out together later.
    for (final load in state.batches) {
      state.cancelBatch(load.id);
    }
    for (final g in state.garments) {
      state.moveToCloset(g.id);
    }
    state
      ..addLaundromat('Sparkle Laundry')
      ..setRail(GarmentCategory.shoes, true);
    await hold(1500);

    // The tabs all stay alive behind each other, so look inside the
    // screen in front.
    final closet = find.byType(ClosetScreen);
    final closetScroll = find.descendant(of: closet, matching: find.byType(CustomScrollView)).first;
    Finder tile(String name) => find.byWidgetPredicate((w) => w is GarmentTile && w.garment.name == name).first;
    Finder tab(String label) => find.descendant(of: find.byType(AppTabBar), matching: find.text(label));

    // 1. The closet.
    mark('closet-start');
    await hold(1200);
    await drag(closetScroll, const Offset(0, -420), after: 800);
    await drag(closetScroll, const Offset(0, 420), after: 800);
    await tap(find.descendant(of: closet, matching: find.text('Wardrobe')), 2600);
    await tap(find.descendant(of: closet, matching: find.text('Grid')), 1600);
    // Down a little, and open the jeans.
    await drag(closetScroll, const Offset(0, -330), ms: 800);
    await tap(find.descendant(of: tile('Blue jeans'), matching: find.byType(Pressable)), 2200);
    await closeSheet(find.byType(BottomSheet), 1100);
    mark('closet-end');

    // 2. Fit Shuffle.
    await tap(tab('Fits'), 1200);
    mark('shuffle-start');
    await hold(800);
    await tap(find.text('Shuffle'), 2300);
    await tap(find.text('Shuffle'), 2300);
    await tap(find.byWidgetPredicate((w) => w is IconButton && (w.tooltip ?? '').startsWith('Lock ')).first, 900);
    await tap(find.text('Shuffle'), 2300);
    await tap(find.byTooltip('Save fit'), 1300);
    await tap(find.byTooltip('Saved fits'), 1600);
    await tap(find.byType(FitCollage).first, 1600);
    final swatches = find.byWidgetPredicate((w) => w is AnimatedContainer && w.constraints?.maxWidth == 30);
    for (final i in [1, 2, 3, 4]) {
      await tap(swatches.at(i), 750);
    }
    await hold(700);
    mark('shuffle-end');
    while (find.byType(BottomSheet).evaluate().isNotEmpty) {
      await closeSheet(find.byType(BottomSheet), 800);
    }

    // 3. The laundry round trip: wear three pieces, send them out, and
    // one doesn't come back.
    await tap(tab('Closet'), 1200);
    await drag(closetScroll, const Offset(0, 700), ms: 500);
    mark('laundry-start');
    await hold(700);
    for (final name in ['Striped shirt', 'Floral shirt']) {
      await tap(find.descendant(of: tile(name), matching: find.byType(Tooltip)), 1000);
    }
    state.markWorn(state.garments.firstWhere((g) => g.name == 'Black jeans').id);
    await tap(tab('Hamper'), 1200);
    await hold(900);
    await tap(find.textContaining('Drop off').first, 1300);
    await tester.enterText(find.byType(TextField).last, 'Weekend wash');
    await hold(500);
    FocusManager.instance.primaryFocus?.unfocus();
    await hold(800);
    await tap(find.textContaining('Drop off').last, 2600);
    await tap(find.text('Weekend wash').last, 1800);
    await tap(find.descendant(of: find.byType(BatchScreen), matching: find.text('Striped shirt')), 900);
    await tap(find.descendant(of: find.byType(BatchScreen), matching: find.text('Black jeans')), 1100);
    await tap(find.text('Finish check'), 1500);
    await tap(find.text('Move to Missing'), 2600);
    await tap(find.text('Found it').first, 2600);
    mark('laundry-end');
    await hold(500);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
