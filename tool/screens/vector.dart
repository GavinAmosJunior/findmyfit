// Turns what Flutter paints into SVG: icon glyphs read straight from the
// font file, and the shapes a CustomPainter draws.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

String num1(double v) => v.toStringAsFixed(2);

/// Glyph outlines of a TrueType icon font.
class GlyphFont {
  final ByteData _d;
  final _tables = <String, int>{};
  late final int unitsPerEm = _d.getUint16(_tables['head']! + 18);
  late final bool _long = _d.getInt16(_tables['head']! + 50) == 1;

  GlyphFont._(this._d) {
    for (var i = 0; i < _d.getUint16(4); i++) {
      final at = 12 + i * 16;
      _tables[String.fromCharCodes([for (var k = 0; k < 4; k++) _d.getUint8(at + k)])] = _d.getUint32(at + 8);
    }
  }

  static final _cache = <String, GlyphFont?>{};

  /// The app's icon fonts by family; null for fonts without TrueType outlines.
  static GlyphFont? family(String? name) => _cache.putIfAbsent(name ?? '', () {
        final file = File('assets/fonts/${name?.replaceFirst('Phosphor', 'Phosphor-')}.ttf');
        if (name == null || !name.startsWith('Phosphor') || !file.existsSync()) return null;
        return GlyphFont._(ByteData.sublistView(Uint8List.fromList(file.readAsBytesSync())));
      });

  int _glyph(int code) {
    final cmap = _tables['cmap']!;
    for (var i = 0; i < _d.getUint16(cmap + 2); i++) {
      final t = cmap + _d.getUint32(cmap + 4 + i * 8 + 4);
      final format = _d.getUint16(t);
      if (format == 4) {
        final n = _d.getUint16(t + 6) ~/ 2;
        for (var s = 0; s < n; s++) {
          final end = _d.getUint16(t + 14 + s * 2);
          final start = _d.getUint16(t + 16 + n * 2 + s * 2);
          if (code < start || code > end) continue;
          final delta = _d.getInt16(t + 16 + n * 4 + s * 2);
          final at = t + 16 + n * 6 + s * 2;
          final range = _d.getUint16(at);
          return range == 0 ? (code + delta) & 0xFFFF : _d.getUint16(at + range + (code - start) * 2);
        }
      } else if (format == 12) {
        for (var g = 0; g < _d.getUint32(t + 12); g++) {
          final at = t + 16 + g * 12;
          if (code >= _d.getUint32(at) && code <= _d.getUint32(at + 4)) return _d.getUint32(at + 8) + code - _d.getUint32(at);
        }
      }
    }
    return 0;
  }

  /// SVG path data for [code] with its baseline at [at], [size] px tall.
  String? path(int code, Offset at, double size) {
    final id = _glyph(code);
    if (id == 0) return null;
    final loca = _tables['loca']!;
    int off(int i) => _long ? _d.getUint32(loca + i * 4) : _d.getUint16(loca + i * 2) * 2;
    if (off(id) == off(id + 1)) return null;
    var p = _tables['glyf']! + off(id);
    final contours = _d.getInt16(p);
    if (contours <= 0) return null;
    p += 10;
    final ends = [for (var i = 0; i < contours; i++) _d.getUint16(p + i * 2)];
    p += contours * 2;
    p += 2 + _d.getUint16(p);
    final n = ends.last + 1;
    final flags = <int>[];
    while (flags.length < n) {
      final f = _d.getUint8(p++);
      flags.add(f);
      if (f & 8 != 0) flags.addAll(List.filled(_d.getUint8(p++), f));
    }
    List<int> coords(int short, int same) {
      var v = 0;
      return [
        for (var i = 0; i < n; i++)
          () {
            if (flags[i] & short != 0) {
              final d = _d.getUint8(p++);
              v += flags[i] & same != 0 ? d : -d;
            } else if (flags[i] & same == 0) {
              v += _d.getInt16(p);
              p += 2;
            }
            return v;
          }()
      ];
    }

    final xs = coords(2, 16), ys = coords(4, 32);
    final k = size / unitsPerEm;
    Offset pt(int i) => Offset(at.dx + xs[i] * k, at.dy - ys[i] * k);
    String f(Offset o) => '${num1(o.dx)} ${num1(o.dy)}';
    final out = StringBuffer();
    var first = 0;
    for (final end in ends) {
      final len = end - first + 1;
      int ix(int i) => first + i % len;
      bool on(int i) => flags[ix(i)] & 1 != 0;
      var s = 0;
      while (s < len && !on(s)) {
        s++;
      }
      final start = s == len ? (pt(first) + pt(end)) / 2 : pt(ix(s));
      if (s == len) s = -1;
      out.write('M${f(start)}');
      for (var i = s + 1; i <= s + len; i++) {
        if (on(i)) {
          out.write('L${f(pt(ix(i)))}');
        } else {
          final next = on(i + 1) ? pt(ix(i + 1)) : (pt(ix(i)) + pt(ix(i + 1))) / 2;
          out.write('Q${f(pt(ix(i)))} ${f(i == s + len ? start : next)}');
          if (on(i + 1)) i++;
        }
      }
      out.write('Z');
      first = end + 1;
    }
    return '$out';
  }
}

/// A canvas that writes down shapes as SVG instead of drawing them.
class SvgCanvas implements Canvas {
  final out = StringBuffer();
  final String Function(Color) tone;
  final _stack = <Matrix4>[];
  Matrix4 _m;

  SvgCanvas(Matrix4 start, this.tone) : _m = start.clone();

  Offset _p(Offset o) => MatrixUtils.transformPoint(_m, o);

  void _path(Path path, Paint paint) {
    if (paint.color.a < 0.03) return;
    final d = StringBuffer();
    for (final m in path.computeMetrics()) {
      if (m.length < 0.01) continue;
      final step = m.length < 40 ? 0.75 : 1.5;
      for (var at = 0.0;; at += step) {
        final o = _p(m.getTangentForOffset(at > m.length ? m.length : at)!.position);
        d.write('${at == 0 ? 'M' : 'L'}${num1(o.dx)} ${num1(o.dy)}');
        if (at >= m.length) break;
      }
      if (m.isClosed) d.write('Z');
    }
    if (d.isEmpty) return;
    final c = tone(paint.color);
    final alpha = paint.color.a < 0.99 ? ' opacity="${num1(paint.color.a)}"' : '';
    out.write(paint.style == PaintingStyle.stroke
        ? '<path d="$d" fill="none" stroke="$c" stroke-width="${num1(paint.strokeWidth * _m.getMaxScaleOnAxis())}" stroke-linecap="${paint.strokeCap.name}"$alpha/>'
        : '<path d="$d" fill="$c"$alpha/>');
  }

  @override
  void drawPath(Path path, Paint paint) => _path(path, paint);
  @override
  void drawRect(Rect rect, Paint paint) => _path(Path()..addRect(rect), paint);
  @override
  void drawRRect(RRect r, Paint paint) => _path(Path()..addRRect(r), paint);
  @override
  void drawDRRect(RRect a, RRect b, Paint paint) => _path(Path.combine(PathOperation.difference, Path()..addRRect(a), Path()..addRRect(b)), paint);
  @override
  void drawOval(Rect rect, Paint paint) => _path(Path()..addOval(rect), paint);
  @override
  void drawCircle(Offset c, double r, Paint paint) => _path(Path()..addOval(Rect.fromCircle(center: c, radius: r)), paint);
  @override
  void drawLine(Offset a, Offset b, Paint paint) => _path(
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy),
      Paint()
        ..color = paint.color
        ..strokeWidth = paint.strokeWidth
        ..strokeCap = paint.strokeCap
        ..style = PaintingStyle.stroke);
  @override
  void drawArc(Rect rect, double start, double sweep, bool center, Paint paint) => _path(Path()..addArc(rect, start, sweep), paint);
  @override
  void save() => _stack.add(_m.clone());
  @override
  void saveLayer(Rect? bounds, Paint paint) => save();
  @override
  void restore() => _m = _stack.removeLast();
  @override
  int getSaveCount() => _stack.length + 1;
  @override
  void restoreToCount(int count) {
    while (_stack.length + 1 > count) {
      restore();
    }
  }

  @override
  void translate(double dx, double dy) => _m.translateByDouble(dx, dy, 0, 1);
  @override
  void scale(double sx, [double? sy]) => _m.scaleByDouble(sx, sy ?? sx, 1, 1);
  @override
  void rotate(double radians) => _m.rotateZ(radians);

  @override
  dynamic noSuchMethod(Invocation i) => null; // clips and pictures: nothing to write
}
