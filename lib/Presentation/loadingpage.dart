import 'dart:async';

import 'package:colorschema/Presentation/results_screen.dart';
import 'package:colorschema/core/Network/networkhelper.dart';
import 'package:colorschema/core/models/palette.dart';
import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:colorschema/module/slectordata.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' show ClientException;

/// Fetches a palette from The Color API, then replaces itself with results.
/// On failure it stays on screen with a retry option instead of popping.
class LoadingPage extends StatefulWidget {
  const LoadingPage({
    super.key,
    required this.colorcode,
    required this.mode,
    this.count = 3,
  });

  /// Normalized 6-digit hex without `#`.
  final String colorcode;

  /// The Color API `mode` value.
  final String mode;
  final int count;

  @override
  State<LoadingPage> createState() => _LoadingPageState();
}

class _LoadingPageState extends State<LoadingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();
  String? _error;

  String get _modeLabel => schemeModes
      .firstWhere(
        (m) => m.apiValue == widget.mode.toLowerCase(),
        orElse: () => schemeModes.first,
      )
      .label;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final url = Uri.https('www.thecolorapi.com', '/scheme', {
        'hex': widget.colorcode,
        'count': '${widget.count}',
        'mode': widget.mode.toLowerCase(),
      });
      final json = await NetworkHelper(url: url.toString()).getData();
      final palette = Palette.fromSchemeResponse(
        json,
        seedHex: widget.colorcode,
        mode: widget.mode.toLowerCase(),
      );
      if (!mounted) return;
      // Replace this screen so "back" from results returns to the home page.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ResultPage(palette: palette)),
      );
    } catch (e) {
      debugPrint('Failed to load palette: $e');
      if (!mounted) return;
      setState(() {
        _error = e is ClientException || e is TimeoutException
            ? "You seem to be offline or the connection is slow. Check your "
                  "network and try again."
            : "The Color API couldn't create this palette right now. "
                  "Please try again in a moment.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final seed = HexColor.toColor(widget.colorcode);
    final fg = HexColor.foregroundFor(seed);
    final hsl = HSLColor.fromColor(seed);

    return Scaffold(
      backgroundColor: seed,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Cancel',
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: fg),
                ),
              ),
              const Spacer(),
              if (_error == null) ...[
                SizedBox(
                  height: 120,
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, _) => Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < 5; i++)
                          _Bar(
                            phase: (_pulse.value + i * 0.15) % 1,
                            color: hsl
                                .withHue((hsl.hue + i * 36) % 360)
                                .withLightness(
                                  (hsl.lightness + (i.isEven ? 0.12 : -0.08))
                                      .clamp(0.15, 0.85),
                                )
                                .toColor(),
                            border: fg.withValues(alpha: 0.4),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Mixing your $_modeLabel palette…',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    color: fg,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'From #${widget.colorcode}',
                  style: GoogleFonts.robotoMono(
                    color: fg.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
              ] else
                _ErrorCard(message: _error!, onRetry: _load),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.phase, required this.color, required this.border});

  final double phase;
  final Color color, border;

  @override
  Widget build(BuildContext context) {
    // Triangle wave 0..1..0 for a smooth rise and fall.
    final t = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    return Container(
      width: 28,
      height: 40 + 80 * Curves.easeInOut.transform(t),
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 40, color: MUTED),
          const SizedBox(height: 12),
          Text(
            "Couldn't generate palette",
            style: GoogleFonts.inter(
              color: PRIMARY,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: MUTED, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: PRIMARY,
                    side: const BorderSide(color: BORDER),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Go back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: onRetry,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: PRIMARY,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Try again'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
