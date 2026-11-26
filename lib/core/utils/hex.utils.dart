import 'dart:math';

import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:flutter/material.dart';

/// Helpers for working with hex color codes.
class HexColor {
  HexColor._();

  static final RegExp _hexDigits = RegExp(r'^[0-9a-fA-F]+$');
  static final Random _random = Random();

  /// Returns a 6-digit uppercase hex code without `#`, or null when [input]
  /// is not a valid 3- or 6-digit hex color. A leading `#` is allowed.
  static String? normalize(String input) {
    var value = input.trim();
    if (value.startsWith('#')) value = value.substring(1);
    if (!_hexDigits.hasMatch(value)) return null;
    if (value.length == 3) {
      value = value.split('').map((c) => '$c$c').join();
    }
    if (value.length != 6) return null;
    return value.toUpperCase();
  }

  /// Converts a normalized 6-digit hex code to an opaque [Color].
  static Color toColor(String hex6) => Color(int.parse('FF$hex6', radix: 16));

  /// A random opaque color as a normalized hex code.
  static String random() => _random
      .nextInt(0x1000000)
      .toRadixString(16)
      .padLeft(6, '0')
      .toUpperCase();

  /// A readable text color for content drawn on top of [background].
  static Color foregroundFor(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? Colors.white
      : PRIMARY;
}
