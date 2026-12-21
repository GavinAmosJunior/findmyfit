// Turns a rendered screen into its wireframe: the same layout, read from
// the live render tree, redrawn as plain boxes, crossed picture frames,
// icons and labels in gray. Every wireframe matches its screen exactly.
//
// Comes out twice: as a PNG, and as an SVG whose boxes and text are real
// layers, so it opens editable in Figma or Sketch.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'vector.dart';

const _line = Color(0xFF8E8E93);
const _soft = Color(0xFFC7C7CC);
const _pic = Color(0xFFEFEFF1);
const _dark = Color(0xFF6E6E73);
const _text = Color(0xFF3A3A3C);

abstract class _Shape {
  final Rect clip;
  final double opacity;

  const _Shape(this.clip, this.opacity);

  void paint(Canvas c);
  String svg();
}

String _n(double v) => v.toStringAsFixed(1);
String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

class _Box extends _Shape {
  final Rect rect;
  final double radius;
  final Color? fill;
  final Color? stroke;
  final bool cross;

  const _Box(super.clip, super.opacity, this.rect, this.radius, {this.fill, this.stroke, this.cross = false});

  double get r => math.min(radius, rect.shortestSide / 2);

  @override
  void paint(Canvas c) {
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(r));
    if (fill != null) c.drawRRect(rr, Paint()..color = fill!);
    final p = Paint()
      ..color = stroke ?? _line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    if (cross) {
      c.save();
      c.clipRRect(rr);
      c.drawLine(rect.topLeft, rect.bottomRight, p);
      c.drawLine(rect.topRight, rect.bottomLeft, p);
      c.restore();
    }
    if (stroke != null) c.drawRRect(rr.deflate(0.5), p);
  }

  @override
  String svg() {
    final b = StringBuffer(
      '<rect x="${_n(rect.left)}" y="${_n(rect.top)}" width="${_n(rect.width)}" height="${_n(rect.height)}" rx="${_n(r)}" fill="${fill == null ? 'none' : _hex(fill!)}"${fill != null && fill!.a < 1 ? ' fill-opacity="${fill!.a.toStringAsFixed(2)}"' : ''}${stroke == null ? '' : ' stroke="${_hex(stroke!)}"'}/>',
    );
    if (cross) {
      b.write(
        '<path d="M${_n(rect.left)} ${_n(rect.top)}L${_n(rect.right)} ${_n(rect.bottom)}M${_n(rect.right)} ${_n(rect.top)}L${_n(rect.left)} ${_n(rect.bottom)}" stroke="${_hex(stroke ?? _line)}" fill="none"/>',
      );
    }
    return b.toString();
  }
}

class _Label extends _Shape {
  final Offset at;
  final double scale;
  final double width;
  final String text;
  final TextStyle style;
  final TextAlign align;
  final TextDirection direction;
  final int? maxLines;
  final bool icon;

  const _Label(super.clip, super.opacity, this.at, this.scale, this.width, this.text, this.style, this.align, this.direction, this.maxLines, this.icon);

  TextPainter _painter() => TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: align,
    textDirection: direction,
    maxLines: maxLines,
    ellipsis: maxLines == null ? null : '…',
  )..layout(minWidth: width, maxWidth: width + 0.5);

  @override
  void paint(Canvas c) {
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(scale);
    _painter().paint(c, Offset.zero);
    c.restore();
  }

  @override
  String svg() {
    final tp = _painter();
    final size = (style.fontSize ?? 14) * scale;
    if (icon) {
      // Icon fonts don't travel, so each icon goes along as its outline.
      final base = at + Offset(tp.computeLineMetrics().first.left, tp.computeLineMetrics().first.baseline) * scale;
      final d = GlyphFont.family(style.fontFamily)?.path(text.runes.first, base, size);
      if (d != null) return '<path d="$d" fill="${_hex(style.color!)}"/>';
      final o = at + Offset(tp.width, tp.height) * scale / 2;
      return '<circle cx="${_n(o.dx)}" cy="${_n(o.dy)}" r="${_n(size * 0.36)}" fill="none" stroke="${_hex(style.color!)}" stroke-width="1.5"/>';
    }
    final weight = (style.fontWeight ?? FontWeight.w400).value;
    final b = StringBuffer();
    var start = 0;
    for (final m in tp.computeLineMetrics()) {
      final range = tp.getLineBoundary(TextPosition(offset: math.min(start, text.length)));
      final line = text.substring(range.start, range.end).trimRight();
      b.write(
        '<text x="${_n(at.dx + m.left * scale)}" y="${_n(at.dy + m.baseline * scale)}" font-family="SF Pro, -apple-system, Helvetica, Arial" font-size="${_n(size)}" font-weight="$weight" fill="${_hex(style.color!)}">${const HtmlEscape().convert(line)}</text>',
      );
      start = range.end + 1;
      if (start > text.length) break;
    }
    return b.toString();
  }
}

class _Drawing extends _Shape {
  final Matrix4 matrix;
  final Size size;
  final CustomPainter painter;
  final Rect rect;

  const _Drawing(super.clip, super.opacity, this.matrix, this.size, this.painter, this.rect);

  @override
  void paint(Canvas c) {
    c.saveLayer(null, Paint()..colorFilter = const ColorFilter.matrix([0.2, 0.6, 0.1, 0, 25, 0.2, 0.6, 0.1, 0, 25, 0.2, 0.6, 0.1, 0, 28, 0, 0, 0, 1, 0]));
    c.transform(matrix.storage);
    painter.paint(c, size);
    c.restore();
  }

  @override
  String svg() {
    final canvas = SvgCanvas(matrix, (c) {
      final g = (25 + 255 * (0.2 * c.r + 0.6 * c.g + 0.1 * c.b)).round().clamp(0, 255);
      return _hex(Color.fromARGB(255, g, g, g));
    });
    painter.paint(canvas, size);
    return '${canvas.out}';
  }
}

class Wireframe {
  final Size size;
  final List<_Shape> _shapes;

  Wireframe._(this.size, this._shapes);

  /// Reads the screen under [root].
  factory Wireframe.of(RenderBox root) {
    final out = <_Shape>[];
    final page = Offset.zero & root.size;

    // Fills keep only their weight: ink stays dark, everything else is paper.
    Color shade(Color c) => c.a * (1 - c.computeLuminance()) > 0.6 ? _dark : Colors.white;

    // The last rounded clip: a fill that covers it takes its corners.
    var clipRect = Rect.zero;
    var clipRadius = 0.0;

    void box(Rect r, double radius, Color? color, bool bordered, Rect clip, double o) {
      final seen = r.intersect(clip);
      if (seen.width < 1 || seen.height < 1) return;
      if (radius == 0 && (r.width - clipRect.width).abs() < 1 && (r.height - clipRect.height).abs() < 1 && (r.center - clipRect.center).distance < 1) radius = clipRadius;
      final whole = r.width >= page.width * 0.98 && r.height >= page.height * 0.9;
      if (color != null && color.a > 0.02 && whole) {
        // The page itself is blank paper; a scrim dims what's under it.
        out.add(_Box(clip, o, r, 0, fill: color.a < 0.95 ? _dark.withValues(alpha: 0.28) : Colors.white));
        return;
      }
      if ((color == null || color.a < 0.02) && !bordered) return;
      if (r.height <= 1.5 || r.width <= 1.5) {
        out.add(_Box(clip, o, r, 0, fill: _soft));
        return;
      }
      final fill = color == null || color.a < 0.02 ? null : shade(color);
      out.add(_Box(clip, o, r, radius, fill: fill, stroke: fill == _dark || r.width >= page.width * 0.98 ? null : _line));
    }

    void visit(RenderObject node, Rect clip, double opacity, bool dimText) {
      if (node is RenderBox && !node.hasSize) return;
      final m = node.getTransformTo(root);
      Rect at(Rect r) => MatrixUtils.transformRect(m, r);
      final bounds = node is RenderBox ? at(Offset.zero & node.size) : null;
      if (node is RenderOpacity) opacity *= node.opacity;
      if (node is RenderAnimatedOpacity) opacity *= node.opacity.value;
      if (opacity < 0.05) return;

      if (bounds != null) {
        final b = node as RenderBox;
        final scale = b.size.width == 0 ? 1.0 : bounds.width / b.size.width;
        if (node is RenderParagraph) {
          final text = node.text.toPlainText(includePlaceholders: false);
          final style = node.text.style ?? const TextStyle();
          final icon = text.runes.isNotEmpty && text.runes.every((r) => r >= 0xE000 && r <= 0xF8FF || r > 0xF0000);
          final light = (style.color ?? Colors.black).computeLuminance() > 0.7;
          if (text.trim().isNotEmpty) {
            out.add(
              _Label(
                clip,
                opacity,
                bounds.topLeft,
                scale,
                b.size.width,
                text,
                style.copyWith(color: light && _onDark(out, bounds.center) ? Colors.white : (icon ? _dark : _text), shadows: const [], decoration: TextDecoration.none),
                node.textAlign,
                node.textDirection,
                node.maxLines,
                icon,
              ),
            );
          }
        } else if (node is RenderEditable) {
          final text = node.text?.toPlainText() ?? '';
          if (text.isNotEmpty) {
            out.add(
              _Label(
                clip,
                opacity,
                bounds.topLeft,
                scale,
                b.size.width,
                text,
                (node.text!.style ?? const TextStyle()).copyWith(color: _text),
                node.textAlign,
                node.textDirection,
                node.maxLines,
                false,
              ),
            );
          }
        } else if (node is RenderImage) {
          if (node.image != null) out.add(_Box(clip, opacity, bounds, 6, fill: _pic, stroke: _line, cross: true));
        } else if (node is RenderDecoratedBox) {
          final d = node.decoration;
          if (d is BoxDecoration) {
            final color = d.color ?? d.gradient?.colors.reduce((a, b) => a.a > b.a ? a : b);
            final radius = d.shape == BoxShape.circle ? 999.0 : (d.borderRadius?.resolve(TextDirection.ltr).topLeft.x ?? 0) * scale;
            box(bounds, radius, color, d.border != null, clip, opacity);
          } else if (d is ShapeDecoration) {
            box(bounds, d.shape is StadiumBorder ? 999 : 14, d.color, false, clip, opacity);
          }
        } else if (node is RenderPhysicalShape) {
          final path = node.clipper?.getApproximateClipRect(b.size);
          if (path != null && node.color.a > 0.02) {
            // Buttons are pills; bigger surfaces are cards or sheets.
            box(bounds, bounds.height <= 64 ? 999 : (bounds.width >= page.width * 0.98 ? 0 : 24), node.color, false, clip, opacity);
          }
        } else if (node is RenderPhysicalModel) {
          box(bounds, (node.borderRadius?.topLeft.x ?? 0) * scale, node.color, false, clip, opacity);
        } else if ('${node.runtimeType}' == '_RenderColoredBox') {
          box(bounds, 0, (node as dynamic).color as Color, false, clip, opacity);
        } else if (node is RenderCustomPaint && node.painter != null) {
          final seen = bounds.intersect(clip);
          if (seen.width > 2 && seen.height > 2) out.add(_Drawing(clip, opacity, m, b.size, node.painter!, bounds));
        }
        if (node is RenderClipRect || node is RenderClipRRect || node is RenderClipOval || node is RenderClipPath || '${node.runtimeType}'.contains('Viewport')) {
          clip = clip.intersect(bounds);
          if (clip.width <= 0 || clip.height <= 0) return;
          if (node is RenderClipRRect) {
            clipRect = bounds;
            clipRadius = node.borderRadius.resolve(TextDirection.ltr).topLeft.x * scale;
          } else if (node is RenderClipOval) {
            clipRect = bounds;
            clipRadius = 999;
          }
        }
      }

      void go(RenderObject child) => visit(child, clip, opacity, dimText);
      // The semantics walk leaves out hidden tabs, covered routes and
      // rows that are scrolled away; only semantics-less art needs the
      // plain one.
      if ('${node.runtimeType}' == '_RenderDecoration') {
        // A text field lists its fill last; it belongs underneath.
        final parts = <RenderObject>[];
        node.visitChildren(parts.add);
        parts.reversed.forEach(go);
      } else if (node is RenderExcludeSemantics || node is RenderSemanticsAnnotations || node is RenderIgnorePointer) {
        node.visitChildren(go);
      } else {
        node.visitChildrenForSemantics(go);
      }
      if (node is RenderCustomPaint && node.foregroundPainter != null && bounds != null) {
        out.add(_Drawing(clip, opacity, m, (node as RenderBox).size, node.foregroundPainter!, bounds));
      }
    }

    visit(root, page, 1, false);
    return Wireframe._(root.size, out);
  }

  static bool _onDark(List<_Shape> under, Offset p) {
    for (final s in under.reversed) {
      if (s is _Box && s.rect.contains(p) && s.fill != null && s.fill!.a > 0.9) return s.fill == _dark;
    }
    return false;
  }

  void paint(Canvas c) {
    c.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    for (final s in _shapes) {
      c.save();
      c.clipRect(s.clip);
      if (s.opacity < 0.99) c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, s.opacity));
      s.paint(c);
      if (s.opacity < 0.99) c.restore();
      c.restore();
    }
  }

  String svg(String name) {
    final b = StringBuffer(
      '<svg xmlns="http://www.w3.org/2000/svg" width="${_n(size.width)}" height="${_n(size.height)}" viewBox="0 0 ${_n(size.width)} ${_n(size.height)}"><title>${const HtmlEscape().convert(name)}</title><rect width="100%" height="100%" fill="#ffffff"/>',
    );
    final clips = <Rect, int>{};
    final body = StringBuffer();
    final page = Offset.zero & size;
    for (final s in _shapes) {
      final drawn = s.svg();
      if (drawn.isEmpty) continue;
      final full = s.clip == page;
      final id = full ? 0 : clips.putIfAbsent(s.clip, () => clips.length + 1);
      final attrs = '${full ? '' : ' clip-path="url(#c$id)"'}${s.opacity < 0.99 ? ' opacity="${s.opacity.toStringAsFixed(2)}"' : ''}';
      body.write(attrs.isEmpty ? drawn : '<g$attrs>$drawn</g>');
      body.write('\n');
    }
    b.write('<defs>');
    for (final MapEntry(key: r, value: id) in clips.entries) {
      b.write('<clipPath id="c$id"><rect x="${_n(r.left)}" y="${_n(r.top)}" width="${_n(r.width)}" height="${_n(r.height)}"/></clipPath>');
    }
    b.write('</defs>\n$body</svg>');
    return b.toString();
  }
}
