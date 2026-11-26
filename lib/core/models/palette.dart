import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:flutter/material.dart';

/// One color in a generated palette, with the format strings returned by
/// The Color API so they can be shown and copied without recomputing.
class PaletteColor {
  const PaletteColor({
    required this.hex,
    required this.name,
    String? apiName,
    this.rgb,
    this.hsl,
    this.hsv,
    this.cmyk,
    this.tagline,
    this.matchHex,
  }) : apiName = apiName ?? name;

  /// Normalized 6-digit uppercase hex without `#`.
  final String hex;

  /// Name currently shown (from The Color API or a color.pizza list).
  final String name;

  /// Original name from The Color API, kept so "Classic" naming can be
  /// restored after switching to another list.
  final String apiName;
  final String? rgb, hsl, hsv, cmyk;

  /// One-line description from color.pizza (creative list only).
  final String? tagline;

  /// Hex of the named color that [name] refers to, when it differs from
  /// [hex] (e.g. the nearest RAL paint). Null when the name is for [hex].
  final String? matchHex;

  Color get color => HexColor.toColor(hex);

  PaletteColor copyWithName({
    required String name,
    String? tagline,
    String? matchHex,
  }) => PaletteColor(
    hex: hex,
    name: name,
    apiName: apiName,
    rgb: rgb,
    hsl: hsl,
    hsv: hsv,
    cmyk: cmyk,
    tagline: tagline,
    matchHex: matchHex == hex ? null : matchHex,
  );

  /// Parses one entry of the API's `colors` array. Returns null if the entry
  /// has no usable hex value.
  static PaletteColor? fromApi(Object? json) {
    if (json is! Map) return null;
    String? str(String key) {
      final v = json[key];
      return v is Map && v['value'] is String ? v['value'] as String : null;
    }

    final hex = HexColor.normalize(str('hex') ?? '');
    if (hex == null) return null;
    return PaletteColor(
      hex: hex,
      name: str('name') ?? '#$hex',
      rgb: str('rgb'),
      hsl: str('hsl'),
      hsv: str('hsv'),
      cmyk: str('cmyk'),
    );
  }

  factory PaletteColor.fromJson(Map<String, dynamic> json) => PaletteColor(
    hex: json['hex'] as String,
    name: json['name'] as String,
    apiName: json['apiName'] as String?,
    rgb: json['rgb'] as String?,
    hsl: json['hsl'] as String?,
    hsv: json['hsv'] as String?,
    cmyk: json['cmyk'] as String?,
    tagline: json['tagline'] as String?,
    matchHex: json['matchHex'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'hex': hex,
    'name': name,
    'apiName': apiName,
    'rgb': rgb,
    'hsl': hsl,
    'hsv': hsv,
    'cmyk': cmyk,
    'tagline': tagline,
    'matchHex': matchHex,
  };
}

/// A generated palette: the seed and mode it came from, plus its colors.
class Palette {
  const Palette({
    required this.seedHex,
    required this.mode,
    required this.colors,
    required this.createdAt,
    this.title,
    this.nameList,
  });

  final String seedHex;

  /// The Color API `mode` value, e.g. `triad`.
  final String mode;
  final List<PaletteColor> colors;
  final DateTime createdAt;

  /// Palette title from color.pizza, if one was fetched.
  final String? title;

  /// color.pizza list the names come from (e.g. `bestOf`, `ral`),
  /// `classic` when the user chose The Color API's names, or null when no
  /// naming has been chosen yet (a freshly generated palette).
  final String? nameList;

  /// Identifies "the same palette" for save/unsave, independent of time and
  /// naming.
  String get signature => '$mode|${colors.map((c) => c.hex).join(',')}';

  /// Applies names from a color.pizza [list]. Colors missing from [names]
  /// keep their current name.
  Palette withNames({
    required String list,
    required String? title,
    required Map<String, ({String name, String? tagline, String matchHex})>
    names,
  }) => Palette(
    seedHex: seedHex,
    mode: mode,
    createdAt: createdAt,
    title: title,
    nameList: list,
    colors: [
      for (final c in colors)
        names[c.hex] == null
            ? c
            : c.copyWithName(
                name: names[c.hex]!.name,
                tagline: names[c.hex]!.tagline,
                matchHex: names[c.hex]!.matchHex,
              ),
    ],
  );

  /// Restores The Color API's original names.
  Palette withClassicNames() => Palette(
    seedHex: seedHex,
    mode: mode,
    createdAt: createdAt,
    nameList: 'classic',
    colors: [for (final c in colors) c.copyWithName(name: c.apiName)],
  );

  /// Builds a palette from a `/scheme` response. Throws [FormatException]
  /// when the response has no usable colors.
  factory Palette.fromSchemeResponse(
    Object? json, {
    required String seedHex,
    required String mode,
  }) {
    final raw = json is Map ? json['colors'] : null;
    final colors = raw is List
        ? raw.map(PaletteColor.fromApi).whereType<PaletteColor>().toList()
        : <PaletteColor>[];
    if (colors.isEmpty) {
      throw const FormatException('The Color API returned no colors.');
    }
    return Palette(
      seedHex: seedHex,
      mode: mode,
      colors: colors,
      createdAt: DateTime.now(),
    );
  }

  factory Palette.fromJson(Map<String, dynamic> json) => Palette(
    seedHex: json['seedHex'] as String,
    mode: json['mode'] as String,
    colors: (json['colors'] as List)
        .map((e) => PaletteColor.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    createdAt: DateTime.parse(json['createdAt'] as String),
    title: json['title'] as String?,
    nameList: json['nameList'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'seedHex': seedHex,
    'mode': mode,
    'colors': colors.map((c) => c.toJson()).toList(),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'title': title,
    'nameList': nameList,
  };
}
