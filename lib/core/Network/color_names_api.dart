import 'dart:convert';

import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// A naming style backed by a color.pizza name list.
class NameStyle {
  const NameStyle(this.label, this.list, this.description);

  final String label;

  /// color.pizza `list` value, or null for The Color API's own names.
  final String? list;
  final String description;

  /// True when names are the closest entry in a fixed catalog (paint,
  /// language lists), so the named color can differ visibly from ours.
  bool get isClosestMatch => list != null && list != 'bestOf';
}

/// Naming styles offered in the app. Lists verified against
/// https://api.color.pizza/v1/lists/.
const nameStyles = <NameStyle>[
  NameStyle('Creative', 'bestOf', 'Memorable names with taglines'),
  NameStyle('Classic', null, 'Names from The Color API'),
  NameStyle('RAL paint', 'ral', 'Nearest RAL industrial paint color'),
  NameStyle('Web / CSS', 'html', 'Nearest CSS named color'),
  NameStyle('Basic', 'basic', 'Simple everyday color words'),
  NameStyle('Risograph', 'risograph', 'Nearest risograph printing ink'),
  NameStyle('French', 'french', 'Noms de couleurs en français'),
  NameStyle('Spanish', 'spanish', 'Nombres de colores en español'),
  NameStyle('German', 'german', 'Farbnamen auf Deutsch'),
  NameStyle('Hindi', 'hindi', 'हिन्दी में रंगों के नाम'),
  NameStyle('Japanese', 'japaneseTraditional', 'Traditional Japanese colors'),
];

typedef ColorName = ({String name, String? tagline, String matchHex});

/// Result of naming a set of colors with one list.
class ColorNaming {
  const ColorNaming({
    required this.list,
    required this.title,
    required this.names,
  });

  final String list;
  final String? title;

  /// Keyed by normalized requested hex (uppercase, no `#`).
  final Map<String, ColorName> names;
}

class ColorNamesException implements Exception {
  const ColorNamesException(this.message);
  final String message;
  @override
  String toString() => 'ColorNamesException: $message';
}

/// Client for the color.pizza Color Name API (https://api.color.pizza).
///
/// Free, no key; name data is MIT-licensed and needs attribution. There is no
/// SLA, so callers must treat names as an optional enhancement.
class ColorNamesApi {
  ColorNamesApi({http.Client? client}) : _client = client;

  final http.Client? _client;

  // The service sends `Cache-Control: max-age=86400`; names for a given set
  // of colors don't change, so an in-memory cache avoids repeat requests.
  static final Map<String, ColorNaming> _cache = {};

  @visibleForTesting
  static void clearCache() => _cache.clear();

  Future<ColorNaming> name(List<String> hexes, {String list = 'bestOf'}) async {
    final values = hexes.map((h) => h.toLowerCase()).join(',');
    final key = '$list|$values';
    final cached = _cache[key];
    if (cached != null) return cached;

    final uri = Uri.https('api.color.pizza', '/v1/', {
      'values': values,
      'list': list,
      // Avoid giving two palette colors the same name.
      'noduplicates': 'true',
    });
    final res = await (_client?.get(uri) ?? http.get(uri)).timeout(
      const Duration(seconds: 15),
    );
    if (res.statusCode != 200) {
      throw ColorNamesException('HTTP ${res.statusCode}');
    }
    final json = jsonDecode(res.body);
    if (json is! Map || json['error'] != null || json['colors'] is! List) {
      throw ColorNamesException(
        'Unexpected response: ${json is Map ? json['error'] : json}',
      );
    }

    final names = <String, ColorName>{};
    for (final c in json['colors'] as List) {
      if (c is! Map || c['name'] is! String) continue;
      final requested = HexColor.normalize('${c['requestedHex'] ?? ''}');
      final match = HexColor.normalize('${c['hex'] ?? ''}');
      if (requested == null) continue;
      final tagline = c['tagline'];
      names[requested] = (
        name: c['name'] as String,
        tagline: tagline is String && tagline.isNotEmpty ? tagline : null,
        matchHex: match ?? requested,
      );
    }
    if (names.isEmpty) throw const ColorNamesException('No names returned');

    final title = json['paletteTitle'];
    return _cache[key] = ColorNaming(
      list: list,
      title: title is String && title.isNotEmpty ? title : null,
      names: names,
    );
  }
}
