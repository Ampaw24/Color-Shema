import 'dart:math' as math;

import 'package:colorschema/core/models/palette.dart';
import 'package:flutter/material.dart';

/// WCAG 2.x contrast ratio between two opaque colors (1.0 to 21.0).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = math.max(la, lb), lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// WCAG 2.x pass/fail levels for a contrast ratio.
class WcagResult {
  const WcagResult(this.ratio);
  final double ratio;

  bool get aaLarge => ratio >= 3;
  bool get aaNormal => ratio >= 4.5;
  bool get aaaLarge => ratio >= 4.5;
  bool get aaaNormal => ratio >= 7;

  /// Best level reached for normal-size body text.
  String get label {
    if (aaaNormal) return 'AAA';
    if (aaNormal) return 'AA';
    if (aaLarge) return 'AA Large';
    return 'Fail';
  }

  String get ratioLabel => '${ratio.toStringAsFixed(2)}:1';
}

/// Lighter tints (mixed with white) and darker shades (mixed with black).
List<Color> tintsAndShades(Color base, {int steps = 4}) {
  return [
    for (var i = steps; i >= 1; i--)
      Color.lerp(base, Colors.white, i / (steps + 1))!,
    base,
    for (var i = 1; i <= steps; i++)
      Color.lerp(base, Colors.black, i / (steps + 1))!,
  ];
}

/// Color-vision deficiencies the app can simulate.
enum VisionType {
  normal('Normal vision', 'Typical color vision'),
  protanopia('Protanopia', 'No red cones (about 1% of males)'),
  deuteranopia('Deuteranopia', 'No green cones (about 1% of males)'),
  tritanopia('Tritanopia', 'No blue cones (rare)'),
  achromatopsia('Achromatopsia', 'No color perception (very rare)');

  const VisionType(this.label, this.description);
  final String label;
  final String description;
}

// Machado, Oliveira & Fernandes (2009) matrices at full severity, applied to
// linear RGB. These approximate perception; they are not a diagnosis tool.
const _cvdMatrices = <VisionType, List<double>>{
  VisionType.protanopia: [
    0.152286, 1.052583, -0.204868, //
    0.114503, 0.786281, 0.099216,
    -0.003882, -0.048116, 1.051998,
  ],
  VisionType.deuteranopia: [
    0.367322, 0.860646, -0.227968, //
    0.280085, 0.672501, 0.047413,
    -0.011820, 0.042940, 0.968881,
  ],
  VisionType.tritanopia: [
    1.255528, -0.076749, -0.178779, //
    -0.078411, 0.930809, 0.147602,
    0.004733, 0.691367, 0.303900,
  ],
};

double _toLinear(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _toSrgb(double c) {
  final v = c <= 0.0031308
      ? c * 12.92
      : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;
  return v.clamp(0.0, 1.0);
}

/// Approximates how [color] appears to someone with [type].
Color simulateVision(Color color, VisionType type) {
  if (type == VisionType.normal) return color;
  final r = _toLinear(color.r), g = _toLinear(color.g), b = _toLinear(color.b);
  if (type == VisionType.achromatopsia) {
    final y = _toSrgb(0.2126 * r + 0.7152 * g + 0.0722 * b);
    return Color.from(alpha: 1, red: y, green: y, blue: y);
  }
  final m = _cvdMatrices[type]!;
  return Color.from(
    alpha: 1,
    red: _toSrgb(m[0] * r + m[1] * g + m[2] * b),
    green: _toSrgb(m[3] * r + m[4] * g + m[5] * b),
    blue: _toSrgb(m[6] * r + m[7] * g + m[8] * b),
  );
}

/// Code formats a palette can be exported to.
enum ExportFormat {
  css('CSS'),
  scss('SCSS'),
  tailwind('Tailwind v4'),
  flutter('Flutter'),
  swiftui('SwiftUI'),
  json('JSON');

  const ExportFormat(this.label);
  final String label;
}

/// Unique, code-safe identifiers for each color, derived from its name.
List<String> _identifiers(List<PaletteColor> colors, {bool camel = false}) {
  final seen = <String, int>{};
  return [
    for (final c in colors)
      () {
        final words = c.name
            .toLowerCase()
            .replaceAll(RegExp('[^a-z0-9]+'), ' ')
            .trim()
            .split(' ')
            .where((w) => w.isNotEmpty)
            .toList();
        if (words.isEmpty) words.add('color');
        var id = camel
            ? words.first +
                  words
                      .skip(1)
                      .map((w) => w[0].toUpperCase() + w.substring(1))
                      .join()
            : words.join('-');
        if (RegExp('^[0-9]').hasMatch(id)) id = camel ? 'c$id' : 'c-$id';
        final n = (seen[id] ?? 0) + 1;
        seen[id] = n;
        return n == 1 ? id : (camel ? '$id$n' : '$id-$n');
      }(),
  ];
}

/// Renders [palette] as source code in the given [format].
String exportPalette(Palette palette, ExportFormat format) {
  final c = palette.colors;
  switch (format) {
    case ExportFormat.css:
      final ids = _identifiers(c);
      return ':root {\n${[for (var i = 0; i < c.length; i++) '  --${ids[i]}: #${c[i].hex};'].join('\n')}\n}';
    case ExportFormat.scss:
      final ids = _identifiers(c);
      return [
        for (var i = 0; i < c.length; i++) '\$${ids[i]}: #${c[i].hex};',
      ].join('\n');
    case ExportFormat.tailwind:
      final ids = _identifiers(c);
      return '@theme {\n${[for (var i = 0; i < c.length; i++) '  --color-${ids[i]}: #${c[i].hex};'].join('\n')}\n}';
    case ExportFormat.flutter:
      final ids = _identifiers(c, camel: true);
      return 'import \'package:flutter/material.dart\';\n\n'
          'class AppPalette {\n'
          '  AppPalette._();\n'
          '${[for (var i = 0; i < c.length; i++) '  static const ${ids[i]} = Color(0xFF${c[i].hex});'].join('\n')}\n'
          '}';
    case ExportFormat.swiftui:
      final ids = _identifiers(c, camel: true);
      String comp(String hex, int start) =>
          (int.parse(hex.substring(start, start + 2), radix: 16) / 255)
              .toStringAsFixed(3);
      return 'import SwiftUI\n\n'
          'extension Color {\n'
          '${[for (var i = 0; i < c.length; i++) '  static let ${ids[i]} = Color(red: ${comp(c[i].hex, 0)}, green: ${comp(c[i].hex, 2)}, blue: ${comp(c[i].hex, 4)})'].join('\n')}\n'
          '}';
    case ExportFormat.json:
      final rows = [
        for (final p in c)
          '    { "name": "${p.name.replaceAll('"', r'\"')}", "hex": "#${p.hex}" }',
      ];
      return '{\n  "mode": "${palette.mode}",\n  "seed": "#${palette.seedHex}",\n  "colors": [\n${rows.join(',\n')}\n  ]\n}';
  }
}

/// CSS `linear-gradient` through every palette color.
String cssGradient(Palette palette, {int angle = 90}) =>
    'linear-gradient(${angle}deg, ${palette.colors.map((c) => '#${c.hex}').join(', ')})';

/// Normalized 6-digit uppercase hex (no `#`) for an opaque [color].
String hexOf(Color color) => (color.toARGB32() & 0xFFFFFF)
    .toRadixString(16)
    .padLeft(6, '0')
    .toUpperCase();

/// A suggested contrast fix: the adjusted color and the ratio it reaches.
class ContrastFix {
  const ContrastFix(this.color, this.ratio);
  final Color color;
  final double ratio;
  String get hex => hexOf(color);
}

/// Finds the closest variant of [color] that reaches [target] contrast
/// against [against], changing only HSL lightness (hue and saturation stay
/// the same, so the color still reads as "the same color").
///
/// Returns [color] itself when it already passes, or null when no lightness
/// reaches [target] (e.g. AAA 7:1 against a mid-gray).
ContrastFix? accessibleVariant(
  Color color,
  Color against, {
  double target = 4.5,
}) {
  final current = contrastRatio(color, against);
  if (current >= target) return ContrastFix(color, current);

  final hsl = HSLColor.fromColor(color);
  final bgLum = against.computeLuminance();
  // Snap to 8-bit channels so the checked color is exactly the hex users copy.
  Color at(double l) =>
      Color(hsl.withLightness(l.clamp(0.0, 1.0)).toColor().toARGB32());
  double lum(double l) => at(l).computeLuminance();

  // Luminance needed on each side of the background to hit the target.
  final darkLimit = (bgLum + 0.05) / target - 0.05;
  final lightLimit = target * (bgLum + 0.05) - 0.05;

  // With fixed hue and saturation, luminance rises monotonically with HSL
  // lightness, so each side can be binary-searched.
  double? darker, lighter;
  if (darkLimit >= 0 && lum(0) <= darkLimit) {
    var lo = 0.0, hi = hsl.lightness;
    for (var i = 0; i < 30; i++) {
      final mid = (lo + hi) / 2;
      if (lum(mid) <= darkLimit) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    darker = lo;
  }
  if (lightLimit <= 1 && lum(1) >= lightLimit) {
    var lo = hsl.lightness, hi = 1.0;
    for (var i = 0; i < 30; i++) {
      final mid = (lo + hi) / 2;
      if (lum(mid) >= lightLimit) {
        hi = mid;
      } else {
        lo = mid;
      }
    }
    lighter = hi;
  }

  final candidates = [?darker, ?lighter]
    ..sort(
      (a, b) => (a - hsl.lightness).abs().compareTo((b - hsl.lightness).abs()),
    );
  for (final l in candidates) {
    // Rounding to 8-bit channels can dip just under the target; step a
    // little further in the same direction until the rounded color passes.
    final step = l < hsl.lightness ? -0.002 : 0.002;
    for (var k = 0; k < 60; k++) {
      final c = at(l + step * k);
      final ratio = contrastRatio(c, against);
      if (ratio >= target) return ContrastFix(c, ratio);
    }
  }
  return null;
}
