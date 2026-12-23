// Writes the app icon and the logo mark — Hanger check, idea 2 of the
// options in icons.dart — in every size and look the app uses:
//
//   flutter test tool/brand/render_test.dart && dart run flutter_launcher_icons && tool/brand/ios_icons.sh
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'icons.dart';

final icon = options[1];

/// The mark alone: the badge's ring cuts through to whatever is behind.
const markLight = Look('Mark', [Colors.white, Colors.white], ink, Color(0xFFB4B4BC), blue, hole: Color(0x00000000));
const markDark = Look('Mark dark', [Colors.black, Colors.black], Color(0xFFF5F5F7), Color(0xFF7C7C82), Color(0xFF409CFF), hole: Color(0x00000000));
const markMono = Look('Mono', [Colors.black, Colors.black], Colors.white, Colors.white, Colors.white, hole: Color(0x00000000));

void main() {
  testWidgets('brand files', (tester) async {
    addTearDown(tester.view.reset);
    Future<void> write(String path, CustomPainter painter, int px, {double scale = 1}) async {
      final key = GlobalKey();
      tester.view.physicalSize = Size.square(px.toDouble());
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: Center(child: FractionallySizedBox(widthFactor: scale, heightFactor: scale, child: CustomPaint(painter: painter, size: Size.infinite))),
        ),
      );
      final png = await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      });
      File(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!);
    }

    // The app icon, square and unmasked: the system rounds the corners.
    await write('assets/icon/app_icon.png', IconPainter(icon, light), 1024);
    await write('assets/icon/app_icon_dark.png', IconPainter(icon, dark), 1024);
    await write('assets/icon/app_icon_tinted.png', IconPainter(icon, tinted), 1024);
    // Android adaptive and themed icons: the mark inside the safe circle.
    await write('assets/icon/app_icon_foreground.png', IconPainter(icon, markLight, ground: false), 1024, scale: 0.68);
    await write('assets/icon/app_icon_monochrome.png', IconPainter(icon, markMono, ground: false), 1024, scale: 0.68);
    await write('assets/icon/app_icon_background.png', const _GroundOnly(), 1024);
    // For the app's own screens: the mark alone, and the icon itself
    // where the system would show it (notifications, the Home Screen).
    await write('assets/brand/logo_mark.png', IconPainter(icon, markLight, ground: false), 512);
    await write('assets/brand/logo_mark_dark.png', IconPainter(icon, markDark, ground: false), 512);
    await write('assets/brand/app_icon.png', IconPainter(icon, light), 256);
    await write('assets/brand/app_icon_dark.png', IconPainter(icon, dark), 256);

    // The mark the phone shows while the app starts, 148 points wide like
    // on the launch screen it hands over to.
    const ios = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
    for (final (n, suffix) in [(1, ''), (2, '@2x'), (3, '@3x')]) {
      await write('$ios/LaunchImage$suffix.png', IconPainter(icon, markLight, ground: false), 148 * n);
      await write('$ios/LaunchImageDark$suffix.png', IconPainter(icon, markDark, ground: false), 148 * n);
    }
    const res = 'android/app/src/main/res';
    for (final (density, n) in [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) {
      await write('$res/drawable-$density/launch_logo.png', IconPainter(icon, markLight, ground: false), (148 * n).round());
      await write('$res/drawable-night-$density/launch_logo.png', IconPainter(icon, markDark, ground: false), (148 * n).round());
    }

    // The design files: just the icon the app uses.
    const export = 'FindMyFit-Export/4 App icon';
    await write('$export/App icon - Light.png', IconPainter(icon, light), 1024);
    await write('$export/App icon - Dark.png', IconPainter(icon, dark), 1024);
    await write('$export/App icon - Tinted.png', IconPainter(icon, tinted), 1024);
    await write('$export/Logo mark - Light.png', IconPainter(icon, markLight, ground: false), 1024);
    await write('$export/Logo mark - Dark.png', IconPainter(icon, markDark, ground: false), 1024);
  });
}

/// The icon's ground alone, for Android's adaptive background layer.
class _GroundOnly extends CustomPainter {
  const _GroundOnly();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: light.ground).createShader(r));
  }

  @override
  bool shouldRepaint(_GroundOnly old) => false;
}
