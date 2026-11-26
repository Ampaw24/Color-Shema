# Color Schema

A Flutter app that generates color schemes from a hex code using [The Color API](https://www.thecolorapi.com/).

## Features

- **Generate:** pick a seed color (hex, quick picks, random, paste), one of 8 harmony modes, and 3–8 colors.
- **Name:** palette titles and color names from color.pizza in 11 styles: Creative (with taglines), Classic, RAL paint, Web/CSS, Basic, Risograph, French, Spanish, German, Hindi and Japanese. Catalog styles show the matched color next to yours, because they are closest matches, not exact.
- **Fix contrast:** suggests the smallest lightness change (same hue and saturation) that reaches AA, AAA or large-text contrast, in the contrast checker and per color as text on white and on dark.
- **Inspect:** color names; HEX, RGB, HSL, HSV and CMYK values; tints and shades; text contrast with WCAG AA/AAA badges.
- **Check:** UI preview in light and dark, best-contrast color pairs, color-vision simulation (protanopia, deuteranopia, tritanopia, achromatopsia), and a standalone contrast checker.
- **Use:** copy a CSS gradient, or export tokens as CSS, SCSS, Tailwind v4, Flutter, SwiftUI or JSON.
- **Keep:** save palettes on the device (`shared_preferences`). Saved palettes open offline; nothing is synced to a server.

Color-vision simulation uses the Machado et al. (2009) matrices and is approximate. Mode previews on the home screen are drawn locally; the final palette always comes from The Color API.

## External services

| Service | Used for | Key | Notes |
|---|---|---|---|
| [The Color API](https://www.thecolorapi.com/) | `/scheme` palettes, `/id` color names | None | Free third-party service; no SLA reviewed. |
| [color.pizza](https://github.com/meodai/color-name-api) | Palette titles and color names (`/v1/?values=…&list=…`) | None | Name data MIT-licensed; attribution shown in the app. Community-run, no SLA; responses are cached in memory and the app falls back to The Color API names on failure. |

## Requirements

- Flutter 3.35+ (Dart 3.9+) — developed on Flutter 3.47 / Dart 3.13
- Android: JDK 17, Android Gradle Plugin 9.1, Kotlin 2.4, Gradle 9.3
- iOS: Xcode with iOS 15.0+ deployment target

## Getting started

```sh
flutter pub get
flutter run
```

## Useful commands

```sh
flutter analyze             # static analysis
flutter test                # widget tests
dart run flutter_launcher_icons   # regenerate app icons from assets/icon/icon.png
```
