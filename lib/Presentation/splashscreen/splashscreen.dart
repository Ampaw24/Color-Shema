import 'dart:async';

import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/core/utils/image.utils.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../Login-SignUp/login.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _bars = [
    Color(0xFF13262E),
    Color(0xFF0047AB),
    Color(0xFF00897B),
    Color(0xFFFFC107),
    Color(0xFFFF6700),
  ];

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _intro.forward();
    _timer = Timer(const Duration(milliseconds: 2400), _onDoneLoading);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    super.dispose();
  }

  void _onDoneLoading() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => const LoginPage(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      backgroundColor: SURFACE,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _intro,
            builder: (context, _) {
              final t = reduceMotion ? 1.0 : _intro.value;
              final fade = Curves.easeOut.transform(
                ((t - 0.35) / 0.65).clamp(0.0, 1.0),
              );
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: BORDER, width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: PRIMARY.withValues(alpha: 0.06),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Image.asset(AppImages.logo, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 56,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < _bars.length; i++)
                          _GrowBar(
                            color: _bars[i],
                            // Stagger each bar's rise across the first 70%.
                            progress: Curves.easeOutBack.transform(
                              ((t - i * 0.08) / 0.4).clamp(0.0, 1.0),
                            ),
                            maxHeight: 24.0 + (i.isEven ? 32 : 20),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Opacity(
                    opacity: fade,
                    child: Column(
                      children: [
                        Text(
                          'Color Schema',
                          style: GoogleFonts.inter(
                            color: PRIMARY,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: SECONDARY,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'PALETTE STUDIO FOR DESIGNERS',
                              style: GoogleFonts.inter(
                                color: MUTED,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GrowBar extends StatelessWidget {
  const _GrowBar({
    required this.color,
    required this.progress,
    required this.maxHeight,
  });

  final Color color;
  final double progress, maxHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: (maxHeight * progress).clamp(0.0, 64.0),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
