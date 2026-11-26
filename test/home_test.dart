import 'package:colorschema/Presentation/homepage.dart';
import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:colorschema/module/slectordata.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    // Tests run offline; don't let google_fonts try to download fonts.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('HexColor.normalize', () {
    test('accepts 6-digit codes with or without #', () {
      expect(HexColor.normalize('0047ab'), '0047AB');
      expect(HexColor.normalize('#0047AB'), '0047AB');
      expect(HexColor.normalize('  ff6700 '), 'FF6700');
    });

    test('expands 3-digit shorthand', () {
      expect(HexColor.normalize('F60'), 'FF6600');
      expect(HexColor.normalize('#abc'), 'AABBCC');
    });

    test('rejects incomplete or non-hex input', () {
      for (final bad in [
        '',
        '#',
        'FF67',
        '12345',
        '1234567',
        'GGGGGG',
        '00#47AB',
      ]) {
        expect(HexColor.normalize(bad), isNull, reason: bad);
      }
    });

    test('random always yields a valid code', () {
      for (var i = 0; i < 200; i++) {
        expect(HexColor.normalize(HexColor.random()), isNotNull);
      }
    });
  });

  test('scheme modes match the values The Color API accepts', () {
    expect(schemeModes.map((m) => m.apiValue).toSet(), {
      'monochrome',
      'monochrome-dark',
      'monochrome-light',
      'analogic',
      'complement',
      'analogic-complement',
      'triad',
      'quad',
    });
    for (final m in schemeModes) {
      expect(m.preview(const Color(0xFF0047AB)), hasLength(3), reason: m.label);
    }
  });

  group('HomePage', () {
    Future<void> pumpHome(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pump();
    }

    FilledButton generateButton(WidgetTester tester) => tester
        .widget<FilledButton>(find.byWidgetPredicate((w) => w is FilledButton));

    testWidgets('starts with a valid seed and an enabled generate button', (
      tester,
    ) async {
      await pumpHome(tester);
      expect(find.text('#FF6700'), findsOneWidget);
      expect(find.text('Generate Triad palette'), findsOneWidget);
      expect(generateButton(tester).onPressed, isNotNull);
    });

    testWidgets('invalid hex disables generate', (tester) async {
      await pumpHome(tester);
      await tester.enterText(find.byType(TextField), 'FF67');
      await tester.pump();
      expect(generateButton(tester).onPressed, isNull);
      expect(find.text('#——————'), findsOneWidget);
    });

    testWidgets('quick pick and mode selection update the screen', (
      tester,
    ) async {
      await pumpHome(tester);
      await tester.tap(find.bySemanticsLabel('Use color 0047AB'));
      await tester.pump();
      expect(find.text('#0047AB'), findsOneWidget);

      await tester.ensureVisible(find.text('Quad'));
      await tester.pump();
      await tester.tap(find.text('Quad'));
      await tester.pump();
      expect(find.text('Generate Quad palette'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
