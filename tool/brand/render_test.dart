// Draws the FindMyFit mark and writes every logo and icon file:
//
//   flutter test tool/brand/render_test.dart && dart run flutter_launcher_icons
//   then tool/brand/ios_icons.py to give the iPhone icon its dark and tinted looks.
//
// The mark follows Apple's app icon guidance (app-icons.md): one simple,
// bold, centred shape — a hanger, drawn with the weight of an SF Symbol —
// in the app's own colours, ink on a white-to-light-gray ground, with no
// baked-in shadows or highlights for the system to fight. Dark and tinted
// versions keep the same shape.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const ink = Color(0xFF1D1D1F);
const paper = Color(0xFFF5F5F7);

/// The hanger in a 100×100 box: a hook that curls like a question mark,
/// a short neck, shoulders and a straight bar.
class MarkPainter extends CustomPainter {
  final Color color;

  const MarkPainter({this.color = ink});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    canvas.translate(0, 3); // optical centre: the bar is heavier than the hook
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Up from the neck, out to the right, over the top and down the left:
    // an open curl, one smooth line.
    final hook = Path()
      ..moveTo(50, 40)
      ..lineTo(50, 34)
      ..cubicTo(50, 31, 58, 29.5, 58, 23)
      ..cubicTo(58, 18.5, 54.4, 15, 50, 15)
      ..cubicTo(45.6, 15, 42, 18.5, 42, 23);
    canvas.drawPath(hook, stroke);
    final body = Path()
      ..moveTo(50, 40)
      ..lineTo(15, 65)
      ..quadraticBezierTo(10, 69, 16.5, 69)
      ..lineTo(83.5, 69)
      ..quadraticBezierTo(90, 69, 85, 65)
      ..close();
    canvas.drawPath(body, stroke);
  }

  @override
  bool shouldRepaint(MarkPainter old) => old.color != color;
}

void main() {
  testWidgets('brand files', (tester) async {
    Future<void> write(String path, Widget child, int px) async {
      final key = GlobalKey();
      tester.view.physicalSize = Size(px.toDouble(), px.toDouble());
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(RepaintBoundary(key: key, child: child));
      final png = await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      });
      File(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!);
    }

    Widget mark({Color color = ink, double scale = 1, Gradient? ground, Color? fill}) => DecoratedBox(
          decoration: BoxDecoration(gradient: ground, color: fill),
          child: Center(
            child: FractionallySizedBox(
              widthFactor: scale,
              heightFactor: scale,
              child: CustomPaint(painter: MarkPainter(color: color), size: Size.infinite),
            ),
          ),
        );
    const light = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Color(0xFFE6E6EB)]);
    const dark = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3A3A3C), Color(0xFF1C1C1E)]);

    // App icons, square and unmasked: the system rounds the corners.
    await write('assets/icon/app_icon.png', mark(scale: 0.74, ground: light), 1024);
    await write('assets/icon/app_icon_dark.png', mark(color: paper, scale: 0.74, ground: dark), 1024);
    // Tinted: grayscale artwork the system colours itself.
    await write('assets/icon/app_icon_tinted.png', mark(color: Colors.white, scale: 0.74, fill: Colors.black), 1024);
    // Android adaptive and themed icons: the mark inside the safe circle.
    await write('assets/icon/app_icon_foreground.png', mark(scale: 0.5), 1024);
    await write('assets/icon/app_icon_monochrome.png', mark(color: Colors.white, scale: 0.5), 1024);
    await write('assets/icon/app_icon_background.png', mark(scale: 0, ground: light), 1024);
    // The mark alone, for the app's own screens.
    await write('assets/brand/logo_mark.png', mark(), 192);
    await write('assets/brand/logo_mark_dark.png', mark(color: paper), 192);
    tester.view.reset();
  });
}
