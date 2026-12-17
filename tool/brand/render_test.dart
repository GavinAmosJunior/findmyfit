// Draws the FindMyFit mark and writes every logo and icon file:
//
//   flutter test tool/brand/render_test.dart && dart run flutter_launcher_icons
//
// The mark: one thin line, a hanger, its hook ending in a red dot — the
// spot where your piece is. Flat, no shading, nothing else.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const ink = Color(0xFF111111);
const red = Color(0xFFE0262C);

/// The mark in a 100×100 box.
class MarkPainter extends CustomPainter {
  final Color line;

  const MarkPainter({this.line = ink});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    canvas.translate(0, 2); // optical centre
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // The hook: up from the neck and round, like a question mark.
    const c = Offset(41.5, 27), r = 8.5, sweep = -3.75;
    final hook = Path()
      ..moveTo(50, 43)
      ..lineTo(50, 27)
      ..arcTo(Rect.fromCircle(center: c, radius: r), 0, sweep, false);
    canvas.drawPath(hook, stroke);
    // The body: shoulders down to a straight bar.
    final body = Path()
      ..moveTo(50, 43)
      ..lineTo(14, 68)
      ..quadraticBezierTo(9.5, 72, 15.5, 72)
      ..lineTo(84.5, 72)
      ..quadraticBezierTo(90.5, 72, 86, 68)
      ..close();
    canvas.drawPath(body, stroke);
    // Where it is.
    final end = c + Offset.fromDirection(sweep, r);
    canvas.drawCircle(end, 4.8, Paint()..color = red);
  }

  @override
  bool shouldRepaint(MarkPainter old) => old.line != line;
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

    Widget mark({Color line = ink, double scale = 1, Color? bg}) => ColoredBox(
          color: bg ?? Colors.transparent,
          child: Center(
            child: FractionallySizedBox(
              widthFactor: scale,
              heightFactor: scale,
              child: CustomPaint(painter: MarkPainter(line: line), size: Size.infinite),
            ),
          ),
        );

    // App icon: the mark on white. iOS rounds the corners itself.
    await write('assets/icon/app_icon.png', mark(scale: 0.78, bg: Colors.white), 1024);
    // Android adaptive icon: the mark kept inside the safe circle.
    await write('assets/icon/app_icon_foreground.png', mark(scale: 0.56), 1024);
    await write('assets/icon/app_icon_background.png', const ColoredBox(color: Colors.white), 1024);
    // The mark alone, for the app's own screens.
    await write('assets/brand/logo_mark.png', mark(), 192);
    await write('assets/brand/logo_mark_dark.png', mark(line: Colors.white), 192);
    tester.view.reset();
  });
}
