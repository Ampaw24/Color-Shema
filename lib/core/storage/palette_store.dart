import 'dart:convert';

import 'package:colorschema/core/models/palette.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saves palettes on this device so they are available offline.
///
/// Data stays local; nothing is synced to a server.
class PaletteStore {
  PaletteStore._();

  static const _key = 'saved_palettes_v1';

  /// Newest first. Entries that fail to parse are skipped, not fatal.
  static Future<List<Palette>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const [];
    final result = <Palette>[];
    for (final item in raw) {
      try {
        result.add(Palette.fromJson(jsonDecode(item) as Map<String, dynamic>));
      } catch (e) {
        debugPrint('Skipping unreadable saved palette: $e');
      }
    }
    return result;
  }

  static Future<void> _write(List<Palette> palettes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      palettes.map((p) => jsonEncode(p.toJson())).toList(),
    );
  }

  static Future<bool> isSaved(Palette palette) async =>
      (await load()).any((p) => p.signature == palette.signature);

  /// Saves [palette] at the top of the list. Saving the same palette twice
  /// keeps a single copy.
  static Future<void> save(Palette palette) async {
    final all = await load();
    all.removeWhere((p) => p.signature == palette.signature);
    all.insert(0, palette);
    await _write(all);
  }

  /// Replaces a saved palette in place (e.g. after renaming its colors).
  /// Does nothing if [palette] isn't saved.
  static Future<void> update(Palette palette) async {
    final all = await load();
    final i = all.indexWhere((p) => p.signature == palette.signature);
    if (i < 0) return;
    all[i] = palette;
    await _write(all);
  }

  static Future<void> remove(Palette palette) async {
    final all = await load();
    all.removeWhere((p) => p.signature == palette.signature);
    await _write(all);
  }

  /// Re-inserts [palette] at [index], used for undo after a delete.
  static Future<void> restore(Palette palette, int index) async {
    final all = await load();
    all.removeWhere((p) => p.signature == palette.signature);
    all.insert(index.clamp(0, all.length), palette);
    await _write(all);
  }
}
