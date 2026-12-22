// App icon options for FindMyFit: twelve ideas, each one motif, drawn as
// bold flat shapes on a square ground for the system to mask.
//
//   flutter test tool/brand/options_test.dart
//
// Out: design-export/App icons/ — every option at 1024 px in light, dark
// and tinted, a sheet to choose from (with real launcher sizes), and a
// sheet of colours.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'icons.dart';

const _out = 'design-export/App icons';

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
