import 'package:flutter/material.dart';

/// A color-harmony rule supported by The Color API `/scheme` endpoint.
class SchemeMode {
  const SchemeMode({
    required this.label,
    required this.apiValue,
    required this.description,
    required this.preview,
  });

  final String label;

  /// Exact `mode` query value accepted by https://www.thecolorapi.com/scheme.
  final String apiValue;
  final String description;

  /// Builds an approximate three-swatch preview from a seed color.
  /// Illustrative only: the real palette is computed by the API.
  final List<Color> Function(Color seed) preview;
}

List<Color> _hues(Color seed, List<double> offsets) {
  final hsl = HSLColor.fromColor(seed);
  return [for (final d in offsets) hsl.withHue((hsl.hue + d) % 360).toColor()];
}

List<Color> _lightness(Color seed, List<double> values) {
  final hsl = HSLColor.fromColor(seed);
  return [for (final l in values) hsl.withLightness(l).toColor()];
}

List<Color> _complement(Color seed) {
  final hsl = HSLColor.fromColor(seed);
  final opposite = hsl.withHue((hsl.hue + 180) % 360);
  return [
    seed,
    opposite.withLightness((hsl.lightness + 0.2).clamp(0.0, 0.9)).toColor(),
    opposite.toColor(),
  ];
}

final List<SchemeMode> schemeModes = [
  SchemeMode(
    label: 'Monochrome',
    apiValue: 'monochrome',
    description: 'Shades of one hue',
    preview: (c) => _lightness(c, const [0.25, 0.45, 0.65]),
  ),
  SchemeMode(
    label: 'Mono Dark',
    apiValue: 'monochrome-dark',
    description: 'Deep, moody shades',
    preview: (c) => _lightness(c, const [0.12, 0.26, 0.40]),
  ),
  SchemeMode(
    label: 'Mono Light',
    apiValue: 'monochrome-light',
    description: 'Soft, airy tints',
    preview: (c) => _lightness(c, const [0.58, 0.74, 0.88]),
  ),
  SchemeMode(
    label: 'Analogic',
    apiValue: 'analogic',
    description: 'Neighbors on the wheel',
    preview: (c) => _hues(c, const [-30, 0, 30]),
  ),
  SchemeMode(
    label: 'Complement',
    apiValue: 'complement',
    description: 'Opposites that pop',
    preview: _complement,
  ),
  SchemeMode(
    label: 'Analogic Complement',
    apiValue: 'analogic-complement',
    description: 'Neighbors plus contrast',
    preview: (c) => _hues(c, const [-30, 30, 180]),
  ),
  SchemeMode(
    label: 'Triad',
    apiValue: 'triad',
    description: 'Three evenly spaced hues',
    preview: (c) => _hues(c, const [0, 120, 240]),
  ),
  SchemeMode(
    label: 'Quad',
    apiValue: 'quad',
    description: 'Four-way balance',
    preview: (c) => _hues(c, const [90, 180, 270]),
  ),
];
