import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Large live preview of the seed color the user is building a palette from.
class SeedPreviewCard extends StatelessWidget {
  const SeedPreviewCard({
    super.key,
    required this.hex,
    required this.onShuffle,
    this.name,
    this.isLoadingName = false,
  });

  /// Normalized 6-digit hex, or null when the current input is invalid.
  final String? hex;
  final String? name;
  final bool isLoadingName;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    final color = hex == null ? null : HexColor.toColor(hex!);
    final background = color ?? const Color(0xFFE2E8F0);
    final foreground = color == null
        ? const Color(0xFF64748B)
        : HexColor.foregroundFor(background);

    final String subtitle;
    if (hex == null) {
      subtitle = 'Enter a hex code to preview';
    } else if (isLoadingName) {
      subtitle = 'Finding a name…';
    } else {
      subtitle = name ?? 'Custom color';
    }

    return Semantics(
      container: true,
      label: hex == null
          ? 'No valid seed color yet'
          : 'Seed color ${name ?? ''}, hex $hex',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        height: 176,
        padding: const EdgeInsets.fromLTRB(20, 14, 14, 20),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: background.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: foreground.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'SEED COLOR',
                    style: GoogleFonts.inter(
                      color: foreground,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const Spacer(),
                Material(
                  color: foreground.withValues(alpha: 0.12),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Random color',
                    onPressed: onShuffle,
                    icon: Icon(Icons.casino_rounded, color: foreground),
                  ),
                ),
              ],
            ),
            const Spacer(),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                subtitle,
                key: ValueKey(subtitle),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: foreground.withValues(alpha: 0.85),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hex == null ? '#——————' : '#$hex',
              style: GoogleFonts.robotoMono(
                color: foreground,
                fontSize: 34,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
