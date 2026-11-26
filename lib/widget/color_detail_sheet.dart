import 'package:colorschema/core/models/palette.dart';
import 'package:colorschema/core/utils/color_tools.dart';
import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:colorschema/widget/app_feedback.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Opens the detail sheet for [color]. Resolves to `true` when the user taps
/// "Generate from this color". [matchLabel] names the catalog (e.g.
/// "RAL paint") when the color's name is a closest match, not exact.
Future<bool?> showColorDetailSheet(
  BuildContext context,
  PaletteColor color, {
  String? matchLabel,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: SURFACE,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _ColorDetailSheet(color: color, matchLabel: matchLabel),
  );
}

class _ColorDetailSheet extends StatelessWidget {
  const _ColorDetailSheet({required this.color, this.matchLabel});

  final PaletteColor color;
  final String? matchLabel;

  @override
  Widget build(BuildContext context) {
    final base = color.color;
    final fg = HexColor.foregroundFor(base);
    final formats = <(String, String?)>[
      ('HEX', '#${color.hex}'),
      ('RGB', color.rgb),
      ('HSL', color.hsl),
      ('HSV', color.hsv),
      ('CMYK', color.cmyk),
    ].where((f) => f.$2 != null).toList();
    final scale = tintsAndShades(base);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Container(
            height: 140,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: base,
              borderRadius: BorderRadius.circular(24),
            ),
            alignment: Alignment.bottomLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  color.name,
                  style: GoogleFonts.inter(
                    color: fg,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '#${color.hex}',
                  style: GoogleFonts.robotoMono(
                    color: fg.withValues(alpha: 0.85),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (color.tagline != null) ...[
            const SizedBox(height: 12),
            Text(
              color.tagline!,
              style: GoogleFonts.inter(
                color: INK,
                fontSize: 14,
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
            ),
          ],
          if (color.matchHex != null) ...[
            const SizedBox(height: 16),
            _ClosestMatch(color: color, catalog: matchLabel ?? 'named color'),
          ],
          const SizedBox(height: 20),
          const SectionLabel('Use as text'),
          const SizedBox(height: 4),
          Text(
            'Closest shade of this color that passes WCAG AA (4.5:1) as body '
            'text.',
            style: GoogleFonts.inter(color: MUTED, fontSize: 12),
          ),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _TextFixTile(
                    color: base,
                    background: Colors.white,
                    backgroundLabel: 'On white',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TextFixTile(
                    color: base,
                    background: const Color(0xFF0F172A),
                    backgroundLabel: 'On dark',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Formats'),
          const SizedBox(height: 8),
          // Material (not a DecoratedBox) so ListTile ink splashes show.
          Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: BORDER),
            ),
            child: Column(
              children: [
                for (var i = 0; i < formats.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: BORDER),
                  ListTile(
                    dense: true,
                    title: Text(
                      formats[i].$1,
                      style: GoogleFonts.inter(
                        color: MUTED,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      formats[i].$2!,
                      style: GoogleFonts.robotoMono(color: INK, fontSize: 15),
                    ),
                    trailing: const Icon(Icons.copy_rounded, size: 18),
                    onTap: () => copyToClipboard(context, formats[i].$2!),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Tints & shades', trailing: _Hint('Tap to copy')),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  for (final c in scale)
                    Expanded(
                      child: _ScaleChip(
                        color: c,
                        isBase: c == base,
                        onTap: () => copyToClipboard(context, '#${hexOf(c)}'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Text contrast'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ContrastTile(bg: base, fg: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ContrastTile(bg: base, fg: Colors.black),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text('Generate from this color'),
              style: FilledButton.styleFrom(
                backgroundColor: PRIMARY,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: GoogleFonts.inter(color: MUTED, fontSize: 11));
}

class _ScaleChip extends StatelessWidget {
  const _ScaleChip({
    required this.color,
    required this.isBase,
    required this.onTap,
  });

  final Color color;
  final bool isBase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Copy #${hexOf(color)}',
      excludeSemantics: true,
      child: Material(
        color: color,
        child: InkWell(
          onTap: onTap,
          child: isBase
              ? Center(
                  child: Icon(
                    Icons.circle,
                    size: 8,
                    color: HexColor.foregroundFor(color),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _ContrastTile extends StatelessWidget {
  const _ContrastTile({required this.bg, required this.fg});

  final Color bg, fg;

  @override
  Widget build(BuildContext context) {
    final result = WcagResult(contrastRatio(bg, fg));
    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 56,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Aa',
              style: GoogleFonts.inter(
                color: fg,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${fg == Colors.white ? 'White' : 'Black'} text · ${result.ratioLabel}',
            style: GoogleFonts.inter(
              color: INK,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              WcagBadge(label: 'AA', pass: result.aaNormal),
              WcagBadge(label: 'AAA', pass: result.aaaNormal),
              WcagBadge(label: 'Large', pass: result.aaLarge),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shows the color next to the named catalog color it was matched to.
class _ClosestMatch extends StatelessWidget {
  const _ClosestMatch({required this.color, required this.catalog});

  final PaletteColor color;
  final String catalog;

  @override
  Widget build(BuildContext context) {
    final match = HexColor.toColor(color.matchHex!);
    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 72,
              height: 44,
              child: Row(
                children: [
                  Expanded(child: ColoredBox(color: color.color)),
                  Expanded(child: ColoredBox(color: match)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Closest $catalog: ${color.name}',
                  style: GoogleFonts.inter(
                    color: INK,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Yours #${color.hex} \u00b7 named #${color.matchHex}. '
                  'Compare before specifying it.',
                  style: GoogleFonts.inter(color: MUTED, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows whether [color] works as text on [background], and if not, the
/// nearest accessible shade with a copy action.
class _TextFixTile extends StatelessWidget {
  const _TextFixTile({
    required this.color,
    required this.background,
    required this.backgroundLabel,
  });

  final Color color, background;
  final String backgroundLabel;

  @override
  Widget build(BuildContext context) {
    final fix = accessibleVariant(color, background);
    final alreadyPasses = fix != null && fix.color == color;
    final shown = fix?.color ?? color;

    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 56,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BORDER),
            ),
            child: Text(
              'Body text',
              style: GoogleFonts.inter(
                color: shown,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            backgroundLabel,
            style: GoogleFonts.inter(
              color: MUTED,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          if (fix == null)
            Text(
              'No shade of this hue reaches 4.5:1 here.',
              style: GoogleFonts.inter(color: INK, fontSize: 12),
            )
          else if (alreadyPasses)
            Text(
              'Ready to use \u00b7 ${fix.ratio.toStringAsFixed(2)}:1',
              style: GoogleFonts.inter(
                color: const Color(0xFF047857),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => copyToClipboard(context, '#${fix.hex}'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Use #${fix.hex}',
                          style: GoogleFonts.robotoMono(
                            color: INK,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${fix.ratio.toStringAsFixed(2)}:1 (was '
                          '${contrastRatio(color, background).toStringAsFixed(2)}:1)',
                          style: GoogleFonts.inter(color: MUTED, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.copy_rounded, size: 16, color: MUTED),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
