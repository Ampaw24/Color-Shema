import 'package:colorschema/Presentation/contrast_checker.dart';
import 'package:colorschema/Presentation/loadingpage.dart';
import 'package:colorschema/Presentation/results_screen.dart';
import 'package:colorschema/Presentation/saved_palettes.dart';
import 'package:colorschema/core/models/palette.dart';
import 'package:colorschema/core/storage/palette_store.dart';
import 'package:colorschema/core/utils/color_tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Trimmed copy of a real `/scheme` response shape.
Map<String, dynamic> _apiColor(String hex, String name) => {
  'hex': {'value': '#$hex', 'clean': hex},
  'rgb': {'value': 'rgb(0, 0, 0)'},
  'hsl': {'value': 'hsl(0, 0%, 0%)'},
  'name': {'value': name},
};

final _response = {
  'mode': 'triad',
  'colors': [
    _apiColor('82093E', 'Blue Gray'),
    _apiColor('419A07', 'Blue Gray'),
    _apiColor('044CB2', 'Cobalt "Deep"'),
  ],
};

Palette _palette() =>
    Palette.fromSchemeResponse(_response, seedHex: '0047AB', mode: 'triad');

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('contrast', () {
    test('black on white is 21:1 and identical colors are 1:1', () {
      expect(contrastRatio(Colors.black, Colors.white), closeTo(21, 0.01));
      expect(contrastRatio(Colors.red, Colors.red), closeTo(1, 0.0001));
    });

    test('WCAG thresholds', () {
      expect(const WcagResult(4.49).aaNormal, isFalse);
      expect(const WcagResult(4.5).aaNormal, isTrue);
      expect(const WcagResult(3).aaLarge, isTrue);
      expect(const WcagResult(7).label, 'AAA');
      expect(const WcagResult(2.9).label, 'Fail');
    });
  });

  group('vision simulation', () {
    test('normal vision is unchanged', () {
      const c = Color(0xFF0047AB);
      expect(simulateVision(c, VisionType.normal), c);
    });

    test('achromatopsia produces gray', () {
      final g = simulateVision(
        const Color(0xFFFF6700),
        VisionType.achromatopsia,
      );
      expect(g.r, closeTo(g.g, 1e-9));
      expect(g.g, closeTo(g.b, 1e-9));
    });

    test('red and green converge under deuteranopia', () {
      const red = Color(0xFFFF0000), green = Color(0xFF00FF00);
      double dist(Color a, Color b) =>
          (a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs();
      expect(
        dist(
          simulateVision(red, VisionType.deuteranopia),
          simulateVision(green, VisionType.deuteranopia),
        ),
        lessThan(dist(red, green)),
      );
    });
  });

  group('palette model', () {
    test('parses API response and keeps order', () {
      final p = _palette();
      expect(p.colors.map((c) => c.hex), ['82093E', '419A07', '044CB2']);
      expect(p.colors.first.rgb, 'rgb(0, 0, 0)');
    });

    test('throws on empty response', () {
      expect(
        () => Palette.fromSchemeResponse(
          {'colors': []},
          seedHex: 'FFFFFF',
          mode: 'quad',
        ),
        throwsFormatException,
      );
    });

    test('JSON round trip preserves signature', () {
      final p = _palette();
      expect(Palette.fromJson(p.toJson()).signature, p.signature);
    });
  });

  group('export', () {
    test('CSS de-duplicates names', () {
      final css = exportPalette(_palette(), ExportFormat.css);
      expect(css, contains('--blue-gray: #82093E;'));
      expect(css, contains('--blue-gray-2: #419A07;'));
      expect(css, contains('--cobalt-deep: #044CB2;'));
    });

    test('Flutter uses camelCase identifiers', () {
      final code = exportPalette(_palette(), ExportFormat.flutter);
      expect(code, contains('static const blueGray2 = Color(0xFF419A07);'));
    });

    test('JSON escapes quotes', () {
      expect(
        exportPalette(_palette(), ExportFormat.json),
        contains(r'"name": "Cobalt \"Deep\""'),
      );
    });

    test('every format renders', () {
      for (final f in ExportFormat.values) {
        expect(exportPalette(_palette(), f), isNotEmpty, reason: f.label);
      }
    });
  });

  group('PaletteStore', () {
    test('save, de-duplicate, remove and restore', () async {
      final p = _palette();
      await PaletteStore.save(p);
      await PaletteStore.save(p);
      expect(await PaletteStore.load(), hasLength(1));
      expect(await PaletteStore.isSaved(p), isTrue);

      await PaletteStore.remove(p);
      expect(await PaletteStore.isSaved(p), isFalse);

      await PaletteStore.restore(p, 0);
      expect(await PaletteStore.isSaved(p), isTrue);
    });
  });

  group('screens', () {
    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
    }

    testWidgets('results shows colors, saves, and exports', (tester) async {
      phone(tester);
      await tester.pumpWidget(
        MaterialApp(home: ResultPage(palette: _palette())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Triad palette'), findsOneWidget);
      expect(find.text('#044CB2'), findsWidgets);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
      expect(await PaletteStore.isSaved(_palette()), isTrue);

      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      expect(find.text('Export palette'), findsOneWidget);
      expect(find.textContaining('--blue-gray: #82093E;'), findsOneWidget);
    });

    testWidgets('color detail sheet remixes into a new generation', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        MaterialApp(home: ResultPage(palette: _palette())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cobalt "Deep"').first);
      await tester.pumpAndSettle();
      expect(find.text('FORMATS'), findsOneWidget);

      final remix = find.text('Generate from this color');
      await tester.scrollUntilVisible(
        remix,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(remix);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LoadingPage), findsOneWidget);
      expect(
        tester.widget<LoadingPage>(find.byType(LoadingPage)).colorcode,
        '044CB2',
      );
    });

    testWidgets('contrast checker reports 21:1 for black on white', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(const MaterialApp(home: ContrastCheckerPage()));
      await tester.enterText(find.byType(TextField).first, '000000');
      await tester.enterText(find.byType(TextField).last, 'FFFFFF');
      await tester.pump();
      expect(find.text('21.00:1'), findsOneWidget);
    });

    testWidgets('saved palettes shows empty state, then saved items', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(const MaterialApp(home: SavedPalettesPage()));
      await tester.pumpAndSettle();
      expect(find.text('No saved palettes yet'), findsOneWidget);

      await PaletteStore.save(_palette());
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pumpWidget(const MaterialApp(home: SavedPalettesPage()));
      await tester.pumpAndSettle();
      expect(find.text('Triad · #0047AB'), findsOneWidget);
    });
  });
}
