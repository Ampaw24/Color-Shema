import 'dart:ui';
import 'package:colorschema/Presentation/Login-SignUp/login.dart';
import 'package:colorschema/Presentation/Login-SignUp/widget/socialcard.widget.dart';
import 'package:colorschema/Presentation/homepage.dart';
import 'package:colorschema/Presentation/splashscreen/splashscreen.dart';
import 'package:colorschema/core/utils/strings.utils.dart';
import 'package:colorschema/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    // Tests run offline; don't let google_fonts try to download fonts.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('App boots to the splash screen, then shows login', (
    WidgetTester tester,
  ) async {
    // Use a typical phone viewport (iPhone 14: 390x844 @3x).
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('LoginPage contains social logins only and NO text fields', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    // Verify zero text input fields exist
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(TextFormField), findsNothing);

    // Verify social buttons exist
    expect(find.text(SOCIAL_GOOGLE_BUTTON), findsOneWidget);
    expect(find.text(SOCIAL_APPLE_BUTTON), findsOneWidget);
    expect(find.text(SOCIAL_FACEBOOK_BUTTON), findsOneWidget);
    expect(find.text(SOCIAL_GUEST_BUTTON), findsOneWidget);

    // Verify hero palette showcase exists
    expect(find.byType(PaletteShowcaseCard), findsOneWidget);
  });

  testWidgets(
    'Tapping a social button initiates login and navigates to HomePage',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: LoginPage()));

      // Tap the Guest social button
      await tester.tap(find.text(SOCIAL_GUEST_BUTTON));
      await tester.pump();

      // Settle async authentication delay and navigation animation
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      // Verify navigated to HomePage
      expect(find.byType(HomePage), findsOneWidget);
    },
  );
}
