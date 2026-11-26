import 'dart:convert';

import 'package:colorschema/Presentation/contrast_checker.dart';
import 'package:colorschema/Presentation/results_screen.dart';
import 'package:colorschema/core/Network/color_names_api.dart';
import 'package:colorschema/core/models/palette.dart';
import 'package:colorschema/core/utils/color_tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _palette = Palette(
  seedHex: '0047AB',
  mode: 'triad',
  createdAt: DateTime.utc(2026, 11, 26),
  colors: const [
    PaletteColor(hex: '82093E', name: 'Claret'),
    PaletteColor(hex: '419A07', name: 'Christi'),
    PaletteColor(hex: '044CB2', name: 'Cobalt'),
  ],
);

/// Fake color.pizza server. Records requested URIs.
MockClient _fakePizza(List<Uri> calls) => MockClient((req) async {
  calls.add(req.url);
  final list = req.url.queryParameters['list'];
  final hexes = req.url.queryParameters['values']!.split(',');
  final bestOf = list == 'bestOf';
  return http.Response(
    jsonEncode({
      'paletteTitle': bestOf ? 'Once Denim' : 'Capri violet',
      'colors': [
        for (final h in hexes)
          {
            'requestedHex': '#$h',
            'name': bestOf ? 'Fancy $h' : 'RAL $h',
            // Like the live API, even creative names point at a nearby
            // color; RAL names point at a clearly different catalog color.
            'hex': bestOf ? '#820e3b' : '#1b5583',
            'tagline': bestOf ? 'Tagline for $h' : '',
          },
      ],
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
});

/// The ringed "closest match" dots on swatch rows (not icon-button tooltips).
final _matchDots = find.byWidgetPredicate(
  (w) => w is Tooltip && (w.message ?? '').contains('closest match'),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ColorNamesApi.clearCache();
  });

  group('ColorNamesApi', () {
    test('sends list and noduplicates, parses names, caches', () async {
      final calls = <Uri>[];
      final api = ColorNamesApi(client: _fakePizza(calls));

      final naming = await api.name(['82093E', '419A07'], list: 'bestOf');
      expect(calls.single.host, 'api.color.pizza');
      expect(calls.single.queryParameters, {
        'values': '82093e,419a07',
        'list': 'bestOf',
        'noduplicates': 'true',
      });
      expect(naming.title, 'Once Denim');
      expect(naming.names['82093E']!.name, 'Fancy 82093e');
      expect(naming.names['82093E']!.tagline, 'Tagline for 82093e');

      await api.name(['82093E', '419A07'], list: 'bestOf');
      expect(calls, hasLength(1), reason: 'second call should hit the cache');
    });

    test('empty taglines become null', () async {
      final api = ColorNamesApi(client: _fakePizza([]));
      final naming = await api.name(['82093E'], list: 'ral');
      expect(naming.names['82093E']!.tagline, isNull);
      expect(naming.names['82093E']!.matchHex, '1B5583');
    });

    test('error payload and HTTP errors throw', () async {
      final errorBody = ColorNamesApi(
        client: MockClient(
          (_) async => http.Response('{"error":{"status":404}}', 200),
        ),
      );
      expect(
        () => errorBody.name(['82093E']),
        throwsA(isA<ColorNamesException>()),
      );

      final serverDown = ColorNamesApi(
        client: MockClient((_) async => http.Response('oops', 503)),
      );
      expect(
        () => serverDown.name(['82093E']),
        throwsA(isA<ColorNamesException>()),
      );
    });
  });

  group('Palette naming', () {
    test('withNames keeps original names for Classic and round-trips', () {
      final named = _palette.withNames(
        list: 'ral',
        title: 'Capri violet',
        names: {
          '82093E': (name: 'Claret violet', tagline: null, matchHex: '641C34'),
        },
      );
      expect(named.colors[0].name, 'Claret violet');
      expect(named.colors[0].matchHex, '641C34');
      expect(named.colors[1].name, 'Christi', reason: 'unnamed colors kept');

      final restored = Palette.fromJson(named.toJson());
      expect(restored.title, 'Capri violet');
      expect(restored.nameList, 'ral');
      expect(restored.colors[0].apiName, 'Claret');

      final classic = restored.withClassicNames();
      expect(classic.colors[0].name, 'Claret');
      expect(classic.colors[0].matchHex, isNull);
      expect(classic.nameList, 'classic');
    });

    test('old saved JSON without naming fields still loads', () {
      final legacy = {
        'seedHex': '0047AB',
        'mode': 'triad',
        'createdAt': '2026-11-26T00:00:00.000Z',
        'colors': [
          {'hex': '82093E', 'name': 'Claret'},
        ],
      };
      final p = Palette.fromJson(legacy);
      expect(p.colors.single.apiName, 'Claret');
      expect(p.nameList, isNull);
    });
  });

  group('accessibleVariant', () {
    test('returns the color unchanged when it already passes', () {
      final fix = accessibleVariant(const Color(0xFF13262E), Colors.white)!;
      expect(fix.color, const Color(0xFF13262E));
    });

    test('darkens a light brand color just enough, keeping the hue', () {
      const amber = Color(0xFFFFC107);
      final fix = accessibleVariant(amber, Colors.white)!;
      expect(fix.ratio, greaterThanOrEqualTo(4.5));
      expect(contrastRatio(fix.color, Colors.white), greaterThanOrEqualTo(4.5));
      expect(fix.ratio, lessThan(4.75), reason: 'should be a minimal change');
      expect(
        HSLColor.fromColor(fix.color).hue,
        closeTo(HSLColor.fromColor(amber).hue, 2),
      );
    });

    test('lightens a dark color on a dark background', () {
      final fix = accessibleVariant(
        const Color(0xFF3903A4),
        const Color(0xFF0F172A),
      )!;
      expect(fix.color.computeLuminance(), greaterThan(0.05));
      expect(fix.ratio, greaterThanOrEqualTo(4.5));
    });

    test('meets AAA when asked', () {
      final fix = accessibleVariant(
        const Color(0xFF0047AB),
        Colors.white,
        target: 7,
      )!;
      expect(fix.ratio, greaterThanOrEqualTo(7));
    });

    test('returns null when no lightness can reach the target', () {
      // Against mid-gray, neither black nor white reaches 7:1.
      expect(
        accessibleVariant(
          const Color(0xFF808080),
          const Color(0xFF808080),
          target: 7,
        ),
        isNull,
      );
    });
  });

  group('screens', () {
    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
    }

    testWidgets('results auto-names, switches to RAL, and back to Classic', (
      tester,
    ) async {
      phone(tester);
      final api = ColorNamesApi(client: _fakePizza([]));
      await tester.pumpWidget(
        MaterialApp(
          home: ResultPage(palette: _palette, namesApi: api),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('“Once Denim”'), findsOneWidget);
      expect(find.text('Fancy 044cb2'), findsWidgets);
      expect(find.textContaining('color.pizza'), findsOneWidget);
      expect(
        _matchDots,
        findsNothing,
        reason: 'creative names should not show closest-match dots',
      );

      await tester.tap(find.text('RAL paint'));
      await tester.pumpAndSettle();
      expect(find.text('RAL 044cb2'), findsWidgets);
      expect(find.textContaining('closest named colors'), findsOneWidget);
      expect(_matchDots, findsNWidgets(3));

      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      expect(find.text('Cobalt'), findsWidgets);
      expect(find.text('Your palette'), findsOneWidget);
    });

    testWidgets('results falls back to existing names when naming fails', (
      tester,
    ) async {
      phone(tester);
      final api = ColorNamesApi(
        client: MockClient((_) async => http.Response('down', 503)),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ResultPage(palette: _palette, namesApi: api),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cobalt'), findsWidgets);
      expect(find.text('Your palette'), findsOneWidget);
    });

    testWidgets('contrast checker applies the suggested text fix', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(const MaterialApp(home: ContrastCheckerPage()));
      await tester.enterText(find.byType(TextField).first, 'FFC107');
      await tester.enterText(find.byType(TextField).last, 'FFFFFF');
      await tester.pump();

      expect(find.text('Adjust text color'), findsOneWidget);
      final apply = find.text('Apply').first;
      await tester.ensureVisible(apply);
      await tester.pump();
      await tester.tap(apply);
      await tester.pump();

      expect(find.textContaining('already meets'), findsOneWidget);
    });
  });
}
