// App icon options for FindMyFit: twelve ideas, each one motif, drawn as
// bold flat shapes on a square ground for the system to mask.
//
//   flutter test tool/brand/options_test.dart
//
// Out: design-export/App icons/ — every option at 1024 px in light, dark
// and tinted, a sheet to choose from (with real launcher sizes), and a
// sheet of colours.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = 'design-export/App icons';
const ink = Color(0xFF1D1D1F);
const blue = Color(0xFF0A84FF);

/// The colours an icon is drawn in: [fg] for the shape, [soft] for the
/// layer behind it, [accent] for the one thing to notice, [hole] for
/// what shows through.
class Look {
  final String name;
  final List<Color> ground;
  final Color fg, soft, accent;

  const Look(this.name, this.ground, this.fg, this.soft, this.accent);

  Color get hole => Color.lerp(ground.first, ground.last, 0.5)!;
}

const light = Look('Light', [Colors.white, Color(0xFFE6E6EB)], ink, Color(0xFFB4B4BC), blue);
const dark = Look('Dark', [Color(0xFF3A3A3C), Color(0xFF1C1C1E)], Color(0xFFF5F5F7), Color(0xFF7C7C82), Color(0xFF409CFF));
const tinted = Look('Tinted', [Colors.black, Colors.black], Colors.white, Color(0xFF7A7A7A), Color(0xFFC4C4C4));

const colourways = [
  light,
  Look('Graphite', [Color(0xFF48484A), Color(0xFF1C1C1E)], Colors.white, Color(0xFF8E8E93), Color(0xFF64D2FF)),
  Look('Sky', [Color(0xFF6FC7FF), Color(0xFF1E88F5)], Colors.white, Color(0xFFB5DEFF), Color(0xFFDDF1FF)),
  Look('Indigo', [Color(0xFF8583F0), Color(0xFF4B48C8)], Colors.white, Color(0xFFBDBBF7), Color(0xFFE0DFFF)),
  Look('Mint', [Color(0xFF6ADBC6), Color(0xFF17A596)], Colors.white, Color(0xFFB4EDE2), Color(0xFFDDF8F2)),
  Look('Sand', [Color(0xFFF6EFE4), Color(0xFFE2D5C0)], Color(0xFF3B332A), Color(0xFFB9AA93), Color(0xFF8A6F4E)),
];

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Filled with softly rounded corners.
void _solid(Canvas c, Path p, Color color, [double round = 4]) {
  c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, color.a));
  final o = color.withValues(alpha: 1);
  c.drawPath(p, _fill(o));
  c.drawPath(p, _line(o, round));
  c.restore();
}

RRect _rr(double l, double t, double r, double b, double rad) => RRect.fromLTRBR(l, t, r, b, Radius.circular(rad));

Path _tee() => Path()
  ..moveTo(39, 24)
  ..quadraticBezierTo(50, 35, 61, 24)
  ..lineTo(69, 27)
  ..lineTo(85, 41)
  ..lineTo(75, 52)
  ..lineTo(69, 47)
  ..lineTo(69, 77)
  ..lineTo(31, 77)
  ..lineTo(31, 47)
  ..lineTo(25, 52)
  ..lineTo(15, 41)
  ..lineTo(31, 27)
  ..close();

void _hanger(Canvas c, Color color, {double w = 7}) {
  final p = Path()
    ..moveTo(50, 43)
    ..lineTo(50, 37)
    ..cubicTo(50, 34, 58, 32.5, 58, 26)
    ..cubicTo(58, 21.5, 54.4, 18, 50, 18)
    ..cubicTo(45.6, 18, 42, 21.5, 42, 26);
  final b = Path()
    ..moveTo(50, 43)
    ..lineTo(16, 67)
    ..quadraticBezierTo(11, 72, 18, 72)
    ..lineTo(82, 72)
    ..quadraticBezierTo(89, 72, 84, 67)
    ..close();
  c.drawPath(p, _line(color, w));
  c.drawPath(b, _line(color, w));
}

void _check(Canvas c, Offset at, double s, Color color, double w) => c.drawPath(
      Path()
        ..moveTo(at.dx - s, at.dy)
        ..lineTo(at.dx - s * 0.28, at.dy + s * 0.7)
        ..lineTo(at.dx + s, at.dy - s * 0.72),
      _line(color, w),
    );

void _scaled(Canvas c, double s, Offset centre, void Function() draw) {
  c.save();
  c.translate(centre.dx, centre.dy);
  c.scale(s);
  c.translate(-50, -50);
  draw();
  c.restore();
}

typedef Option = ({String name, String why, void Function(Canvas c, Look k) draw});

final List<Option> options = [
  (name: 'Hanger', why: 'Your closet, in one shape', draw: (c, k) => _hanger(c, k.fg)),
  (
    name: 'Hanger check',
    why: 'Everything came back',
    draw: (c, k) {
      // The shoulders of the hanger are the check's own line.
      _scaled(c, 0.92, const Offset(47, 47), () => _hanger(c, k.fg, w: 7.4));
      c.drawCircle(const Offset(75, 69), 19, _fill(k.hole));
      c.drawCircle(const Offset(75, 69), 14.5, _fill(k.accent));
      _check(c, const Offset(75, 69.4), 6.2, k.name == 'Tinted' ? Colors.black : (k.accent.computeLuminance() > 0.5 ? k.ground.last : Colors.white), 4);
    }
  ),
  (
    name: 'Tee check',
    why: 'Each piece, accounted for',
    draw: (c, k) {
      _solid(c, _tee(), k.fg);
      _check(c, const Offset(50, 56), 10, k.hole, 6);
    }
  ),
  (
    name: 'Find a tee',
    why: 'Find + fit, literally',
    draw: (c, k) {
      c.drawLine(const Offset(65, 65), const Offset(81, 81), _line(k.fg, 10));
      c.drawCircle(const Offset(45, 45), 27, _line(k.fg, 7));
      _scaled(c, 0.48, const Offset(45, 45.5), () => _solid(c, _tee(), k.accent, 6));
    }
  ),
  (
    name: 'Washer',
    why: 'The laundry, at a glance',
    draw: (c, k) {
      c.drawRRect(_rr(21, 17, 79, 83, 13), _fill(k.fg));
      c.drawCircle(const Offset(32, 28), 3.6, _fill(k.hole));
      c.drawLine(const Offset(58, 28), const Offset(68, 28), _line(k.hole, 5));
      const o = Offset(50, 57);
      c.drawCircle(o, 19, _fill(k.hole));
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: 14.5)));
      c.drawPath(
        Path()
          ..moveTo(30, 58)
          ..cubicTo(40, 50, 46, 66, 56, 58)
          ..cubicTo(62, 53, 66, 55, 70, 58)
          ..lineTo(70, 80)
          ..lineTo(30, 80)
          ..close(),
        _fill(k.accent),
      );
      c.restore();
    }
  ),
  (
    name: 'Round trip',
    why: 'Out to the laundry and back',
    draw: (c, k) {
      const o = Offset(50, 50);
      final ring = Rect.fromCircle(center: o, radius: 33);
      for (final (start, color) in [(-2.75, k.fg), (0.39, k.accent)]) {
        const sweep = 2.25;
        c.drawArc(ring, start, sweep, false, _line(color, 6.6));
        final end = start + sweep;
        final tip = o + Offset.fromDirection(end + 0.17, 33);
        final back = o + Offset.fromDirection(end - 0.14, 33);
        final n = Offset.fromDirection(end, 1);
        c.drawPath(
          Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo(back.dx + n.dx * 9, back.dy + n.dy * 9)
            ..lineTo(back.dx - n.dx * 9, back.dy - n.dy * 9)
            ..close(),
          _fill(color),
        );
        c.drawPath(
          Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo(back.dx + n.dx * 9, back.dy + n.dy * 9)
            ..lineTo(back.dx - n.dx * 9, back.dy - n.dy * 9)
            ..close(),
          _line(color, 2.4),
        );
      }
      _scaled(c, 0.5, const Offset(50, 50.5), () => _solid(c, _tee(), k.fg, 6));
    }
  ),
  (
    name: 'Three tees',
    why: 'Shuffle through your clothes',
    draw: (c, k) {
      for (final (dx, s, color) in [(22.0, 0.62, k.soft.withValues(alpha: 0.55)), (-22.0, 0.62, k.soft.withValues(alpha: 0.55)), (0.0, 0.84, k.fg)]) {
        _scaled(c, s, Offset(50 + dx, 50), () => _solid(c, _tee(), color));
      }
    }
  ),
  (
    name: 'The missing one',
    why: 'Four pieces out, one not back',
    draw: (c, k) {
      for (final (x, y) in [(33.0, 33.0), (67.0, 33.0), (33.0, 67.0)]) {
        c.drawRRect(_rr(x - 14, y - 14, x + 14, y + 14, 8.5), _fill(k.fg));
      }
      c.drawRRect(_rr(55.6, 55.6, 78.4, 78.4, 6.6), _line(k.accent, 5.2));
    }
  ),
  (
    name: 'Sock pair',
    why: 'Everyone has lost one of these',
    draw: (c, k) {
      Path sock() => Path()
        ..moveTo(36, 20)
        ..lineTo(55, 20)
        ..lineTo(55, 50)
        ..quadraticBezierTo(55, 54, 58, 56)
        ..lineTo(72, 65)
        ..cubicTo(83, 73, 74, 86, 62, 80)
        ..lineTo(42, 69)
        ..quadraticBezierTo(36, 65, 36, 58)
        ..close();
      c.save();
      c.translate(9, -2);
      c.drawPath(sock(), _line(k.accent, 5));
      c.restore();
      c.save();
      c.translate(-13, 3);
      c.drawPath(sock(), _line(k.hole, 13));
      _solid(c, sock(), k.fg, 5);
      c.drawLine(const Offset(35, 31), const Offset(56, 31), _line(k.hole, 3.6)..strokeCap = StrokeCap.butt);
      c.restore();
    }
  ),
  (
    name: 'Wardrobe',
    why: 'Where every piece belongs',
    draw: (c, k) {
      // Two doors, two handles, two feet; one handle marks yours.
      for (final x in [32.0, 68.0]) {
        c.drawLine(Offset(x, 80), Offset(x, 86), _line(k.fg, 7));
      }
      c.drawRRect(RRect.fromLTRBAndCorners(21, 15, 48.4, 81, topLeft: const Radius.circular(11), bottomLeft: const Radius.circular(9), topRight: const Radius.circular(2.5), bottomRight: const Radius.circular(2.5)), _fill(k.fg));
      c.drawRRect(RRect.fromLTRBAndCorners(51.6, 15, 79, 81, topRight: const Radius.circular(11), bottomRight: const Radius.circular(9), topLeft: const Radius.circular(2.5), bottomLeft: const Radius.circular(2.5)), _fill(k.fg));
      c.drawLine(const Offset(42.6, 43), const Offset(42.6, 53), _line(k.hole, 4.2));
      c.drawLine(const Offset(57.4, 43), const Offset(57.4, 53), _line(k.accent, 4.2));
    }
  ),
  (
    name: 'Folded',
    why: 'Clean, folded, back home',
    draw: (c, k) {
      c.drawRRect(_rr(24, 66, 76, 86, 8), _fill(k.soft));
      c.drawRRect(_rr(17.5, 11.5, 82.5, 78.5, 14.5), _fill(k.hole));
      c.drawRRect(_rr(21, 15, 79, 75, 11), _fill(k.fg));
      // A shirt collar: the opening, and a flap either side.
      c.drawPath(Path()..moveTo(41, 13)..lineTo(59, 13)..lineTo(50, 29)..close(), _fill(k.hole));
      c.drawPath(Path()..moveTo(37.5, 13)..lineTo(33, 31)..lineTo(41, 37)..lineTo(50, 29)..lineTo(59, 37)..lineTo(67, 31)..lineTo(62.5, 13), _line(k.hole, 3));
      for (final y in [45.0, 56.0, 67.0]) {
        c.drawCircle(Offset(50, y), 2.5, _fill(k.hole));
      }
    }
  ),
  (
    name: 'Tag',
    why: 'Every piece has its label',
    draw: (c, k) {
      c.save();
      c.translate(50, 50);
      c.rotate(math.pi / 9);
      c.translate(-50, -50);
      final tag = Path()
        ..moveTo(50, 14)
        ..lineTo(71, 32)
        ..lineTo(71, 82)
        ..lineTo(29, 82)
        ..lineTo(29, 32)
        ..close();
      _solid(c, tag, k.fg, 8);
      c.drawCircle(const Offset(50, 31), 5, _fill(k.hole));
      _check(c, const Offset(50, 60), 10.5, k.hole, 6.2);
      c.restore();
    }
  ),
];

class IconPainter extends CustomPainter {
  final Option option;
  final Look look;

  const IconPainter(this.option, this.look);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: look.ground).createShader(r));
    canvas.scale(size.width / 100);
    // Apple's grid: the shape keeps to about two thirds of the square.
    canvas.translate(50, 50);
    canvas.scale(0.88);
    canvas.translate(-50, -50);
    option.draw(canvas, look);
  }

  @override
  bool shouldRepaint(IconPainter old) => true;
}

/// An icon as the Home Screen masks it.
Widget masked(Option o, Look k, double size) => ClipPath(
      clipper: ShapeBorderClipper(shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(size * 0.225))),
      child: CustomPaint(size: Size.square(size), painter: IconPainter(o, k)),
    );

void main() {
  testWidgets('icon options', (tester) async {
    await tester.runAsync(() async {
      final bytes = File('/System/Library/Fonts/SFNS.ttf').readAsBytesSync();
      await (FontLoader('SF')..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    });
    addTearDown(tester.view.reset);
    Future<void> write(String name, Widget child, Size size, {double ratio = 1}) async {
      final key = GlobalKey();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        Directionality(textDirection: TextDirection.ltr, child: Align(alignment: Alignment.topLeft, child: RepaintBoundary(key: key, child: child))),
      );
      final png = await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: ratio);
        return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      });
      File('$_out/$name.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!);
    }

    for (final (i, o) in options.indexed) {
      for (final k in [light, dark, tinted]) {
        await write('${'${i + 1}'.padLeft(2, '0')} ${o.name}/${k.name}', CustomPaint(size: const Size.square(1024), painter: IconPainter(o, k)), const Size.square(1024));
      }
    }

    const h = TextStyle(fontFamily: 'SF', color: ink, fontSize: 44, fontWeight: FontWeight.w700, letterSpacing: -1);
    const t = TextStyle(fontFamily: 'SF', color: ink, fontSize: 19, fontWeight: FontWeight.w600);
    const b = TextStyle(fontFamily: 'SF', color: Color(0xFF6E6E73), fontSize: 15);
    Widget page(String title, String line, Widget body, Size size) => Container(
          width: size.width,
          height: size.height,
          color: const Color(0xFFF5F5F7),
          padding: const EdgeInsets.all(56),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(title, style: h), const SizedBox(height: 6), Text(line, style: b.copyWith(fontSize: 19)), const SizedBox(height: 40), body],
          ),
        );

    const sheet = Size(1400, 1340);
    await write(
      'Choose an icon',
      page(
        'FindMyFit app icon',
        'Twelve ideas. Under each: dark, tinted, and the real size on a Home Screen and in Settings.',
        Wrap(
          spacing: 40,
          runSpacing: 40,
          children: [
            for (final (i, o) in options.indexed)
              SizedBox(
                width: 290,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    masked(o, light, 210),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [masked(o, dark, 60), const SizedBox(width: 10), masked(o, tinted, 60), const SizedBox(width: 22), masked(o, light, 60), const SizedBox(width: 10), masked(o, light, 29)],
                    ),
                    const SizedBox(height: 14),
                    Text('${i + 1}. ${o.name}', style: t),
                    const SizedBox(height: 3),
                    Text(o.why, style: b),
                  ],
                ),
              ),
          ],
        ),
        sheet,
      ),
      sheet,
      ratio: 2,
    );

    const colours = Size(1400, 2230);
    await write(
      'Choose a colour',
      page(
        'Every idea, six colours',
        'Pick a number and a colour, like “6 in Sky”.',
        Column(
          children: [
            Row(children: [const SizedBox(width: 190), for (final k in colourways) SizedBox(width: 180, child: Text(k.name, style: t))]),
            const SizedBox(height: 18),
            for (final (i, o) in options.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: Row(
                  children: [
                    SizedBox(width: 190, child: Text('${i + 1}. ${o.name}', style: t)),
                    for (final k in colourways) SizedBox(width: 180, child: Align(alignment: Alignment.centerLeft, child: masked(o, k, 136))),
                  ],
                ),
              ),
          ],
        ),
        colours,
      ),
      colours,
      ratio: 1.5,
    );
  });
}
