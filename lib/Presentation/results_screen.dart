import 'package:colorschema/Presentation/loadingpage.dart';
import 'package:colorschema/core/Network/color_names_api.dart';
import 'package:colorschema/core/models/palette.dart';
import 'package:colorschema/core/storage/palette_store.dart';
import 'package:colorschema/core/utils/color_tools.dart';
import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:colorschema/module/slectordata.dart';
import 'package:colorschema/widget/app_feedback.dart';
import 'package:colorschema/widget/color_detail_sheet.dart';
import 'package:colorschema/widget/export_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class ResultPage extends StatefulWidget {
  const ResultPage({super.key, required this.palette, this.namesApi});

  final Palette palette;

  /// Injectable for tests; defaults to the live color.pizza client.
  final ColorNamesApi? namesApi;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  bool _saved = false;
  VisionType _vision = VisionType.normal;
  bool _darkPreview = false;
  late Palette _palette = widget.palette;
  late final ColorNamesApi _namesApi = widget.namesApi ?? ColorNamesApi();
  late NameStyle _style = nameStyles.firstWhere(
    (s) => (s.list ?? 'classic') == _palette.nameList,
    orElse: () => nameStyles.firstWhere((s) => s.list == null),
  );
  bool _loadingNames = false;

  String get _modeLabel => schemeModes
      .firstWhere(
        (m) => m.apiValue == _palette.mode,
        orElse: () => schemeModes.first,
      )
      .label;

  @override
  void initState() {
    super.initState();
    PaletteStore.isSaved(_palette).then((saved) {
      if (mounted) setState(() => _saved = saved);
    });
    // Freshly generated palettes get creative names automatically; saved
    // palettes keep whatever naming the user chose.
    if (_palette.nameList == null) {
      _applyStyle(nameStyles.first, userInitiated: false);
    }
  }

  Future<void> _applyStyle(NameStyle style, {bool userInitiated = true}) async {
    if (userInitiated) HapticFeedback.selectionClick();
    final list = style.list;
    if (list == null) {
      setState(() {
        _style = style;
        _palette = _palette.withClassicNames();
      });
      _persistIfSaved();
      return;
    }
    setState(() => _loadingNames = true);
    try {
      final naming = await _namesApi.name([
        for (final c in _palette.colors) c.hex,
      ], list: list);
      if (!mounted) return;
      setState(() {
        _style = style;
        _palette = _palette.withNames(
          list: list,
          title: naming.title,
          // Creative names describe our color; only catalog lists (paint,
          // languages) point at a different swatch worth comparing.
          names: style.isClosestMatch
              ? naming.names
              : {
                  for (final e in naming.names.entries)
                    e.key: (
                      name: e.value.name,
                      tagline: e.value.tagline,
                      matchHex: e.key,
                    ),
                },
        );
      });
      _persistIfSaved();
    } catch (e) {
      debugPrint('Color naming failed: $e');
      if (mounted && userInitiated) {
        showAppMessage(
          context,
          "Couldn't load ${style.label} names right now. Check your "
          'connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingNames = false);
    }
  }

  /// Keeps a saved copy in sync when the user changes naming.
  void _persistIfSaved() {
    if (_saved) PaletteStore.update(_palette);
  }

  Future<void> _toggleSaved() async {
    HapticFeedback.lightImpact();
    if (_saved) {
      await PaletteStore.remove(_palette);
    } else {
      await PaletteStore.save(_palette);
    }
    if (!mounted) return;
    setState(() => _saved = !_saved);
    showAppMessage(
      context,
      _saved ? 'Saved to your palettes' : 'Removed from your palettes',
    );
  }

  Future<void> _openColor(PaletteColor color) async {
    final remix = await showColorDetailSheet(
      context,
      color,
      matchLabel: _style.isClosestMatch ? _style.label : null,
    );
    if (remix != true || !mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LoadingPage(
          colorcode: color.hex,
          mode: _palette.mode,
          count: _palette.colors.length,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SURFACE,
      appBar: AppBar(
        backgroundColor: SURFACE,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: PRIMARY),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$_modeLabel palette',
              style: GoogleFonts.inter(
                color: PRIMARY,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Seed #${_palette.seedHex} · ${_palette.colors.length} colors',
              style: GoogleFonts.inter(color: MUTED, fontSize: 12),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              _NamingHeader(
                palette: _palette,
                style: _style,
                loading: _loadingNames,
                onStyle: _applyStyle,
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Column(
                  children: [
                    for (final c in _palette.colors)
                      _SwatchRow(color: c, onTap: () => _openColor(c)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap a color for formats, tints, shades and contrast.',
                style: GoogleFonts.inter(color: MUTED, fontSize: 12),
              ),
              const SizedBox(height: 28),
              SectionLabel(
                'UI preview',
                trailing: _LightDarkToggle(
                  dark: _darkPreview,
                  onChanged: (v) => setState(() => _darkPreview = v),
                ),
              ),
              const SizedBox(height: 10),
              _UiPreview(palette: _palette, dark: _darkPreview),
              const SizedBox(height: 28),
              const SectionLabel('Accessibility'),
              const SizedBox(height: 10),
              _AccessibilityCard(palette: _palette),
              const SizedBox(height: 28),
              const SectionLabel('Color vision'),
              const SizedBox(height: 10),
              _VisionCard(
                palette: _palette,
                vision: _vision,
                onChanged: (v) => setState(() => _vision = v),
              ),
              const SizedBox(height: 28),
              const SectionLabel('Gradient'),
              const SizedBox(height: 10),
              _GradientCard(palette: _palette),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: SURFACE,
          border: Border(top: BorderSide(color: BORDER)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _toggleSaved,
                    icon: Icon(
                      _saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                    ),
                    label: Text(_saved ? 'Saved' : 'Save'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: PRIMARY,
                      side: const BorderSide(color: BORDER),
                      backgroundColor: Colors.white,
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
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => showExportSheet(context, _palette),
                    icon: const Icon(Icons.code_rounded),
                    label: const Text('Export'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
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
          ),
        ),
      ),
    );
  }
}

class _SwatchRow extends StatelessWidget {
  const _SwatchRow({required this.color, required this.onTap});

  final PaletteColor color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = HexColor.foregroundFor(color.color);
    return Semantics(
      button: true,
      label: '${color.name}, hex ${color.hex}. Open details',
      excludeSemantics: true,
      child: Material(
        color: color.color,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 8, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        color.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: fg,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            '#${color.hex}',
                            style: GoogleFonts.robotoMono(
                              color: fg.withValues(alpha: 0.85),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (color.matchHex != null) ...[
                            const SizedBox(width: 8),
                            Tooltip(
                              message:
                                  'Name refers to #${color.matchHex}, the '
                                  'closest match',
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: HexColor.toColor(color.matchHex!),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: fg, width: 1.5),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copy #${color.hex}',
                  onPressed: () => copyToClipboard(context, '#${color.hex}'),
                  icon: Icon(Icons.copy_rounded, color: fg, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LightDarkToggle extends StatelessWidget {
  const _LightDarkToggle({required this.dark, required this.onChanged});

  final bool dark;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        selectedBackgroundColor: PRIMARY,
        selectedForegroundColor: Colors.white,
        foregroundColor: INK,
        side: const BorderSide(color: BORDER),
        textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      segments: const [
        ButtonSegment(value: false, label: Text('Light')),
        ButtonSegment(value: true, label: Text('Dark')),
      ],
      selected: {dark},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

/// Assigns palette colors to UI roles and renders a small sample screen.
class _UiPreview extends StatelessWidget {
  const _UiPreview({required this.palette, required this.dark});

  final Palette palette;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final colors = palette.colors.map((c) => c.color).toList();
    final byLum = [...colors]
      ..sort((a, b) => a.computeLuminance().compareTo(b.computeLuminance()));
    final darkest = byLum.first, lightest = byLum.last;

    // Primary: the most saturated mid-tone; accent: the most different hue.
    double sat(Color c) => HSLColor.fromColor(c).saturation;
    final mid = colors.where((c) {
      final l = HSLColor.fromColor(c).lightness;
      return l > 0.2 && l < 0.75;
    }).toList();
    final primary = (mid.isEmpty ? colors : mid).reduce(
      (a, b) => sat(a) >= sat(b) ? a : b,
    );
    double hueGap(Color c) {
      final d = (HSLColor.fromColor(c).hue - HSLColor.fromColor(primary).hue)
          .abs();
      return d > 180 ? 360 - d : d;
    }

    final others = colors.where((c) => c != primary).toList();
    final accent = others.isEmpty
        ? lightest
        : others.reduce((a, b) => hueGap(a) >= hueGap(b) ? a : b);

    final bg = dark
        ? Color.lerp(darkest, Colors.black, 0.75)!
        : Color.lerp(lightest, Colors.white, 0.88)!;
    final surface = dark
        ? Color.lerp(darkest, Colors.black, 0.5)!
        : Colors.white;
    final text = dark ? Colors.white : Color.lerp(darkest, Colors.black, 0.6)!;
    final subtext = text.withValues(alpha: 0.65);
    final onPrimary = HexColor.foregroundFor(primary);
    final onAccent = HexColor.foregroundFor(accent);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: BORDER),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.menu_rounded, color: onPrimary, size: 20),
                const SizedBox(width: 10),
                Text(
                  'Studio',
                  style: GoogleFonts.inter(
                    color: onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                CircleAvatar(radius: 12, backgroundColor: accent),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Weekly report',
                  style: GoogleFonts.inter(
                    color: text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your team shipped 12 designs this week.',
                  style: GoogleFonts.inter(color: subtext, fontSize: 13),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: 0.7,
                    minHeight: 8,
                    color: accent,
                    backgroundColor: accent.withValues(alpha: 0.2),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _MockButton(label: 'Approve', bg: primary, fg: onPrimary),
                    const SizedBox(width: 8),
                    _MockButton(label: 'Comment', bg: accent, fg: onAccent),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in palette.colors)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: c.color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    c.name,
                    style: GoogleFonts.inter(
                      color: HexColor.foregroundFor(c.color),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MockButton extends StatelessWidget {
  const _MockButton({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg, fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: fg,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AccessibilityCard extends StatelessWidget {
  const _AccessibilityCard({required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    final c = palette.colors;
    final pairs = <(PaletteColor, PaletteColor, WcagResult)>[
      for (var i = 0; i < c.length; i++)
        for (var j = i + 1; j < c.length; j++)
          (c[i], c[j], WcagResult(contrastRatio(c[i].color, c[j].color))),
    ]..sort((a, b) => b.$3.ratio.compareTo(a.$3.ratio));
    final passing = pairs.where((p) => p.$3.aaNormal).length;

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pairs.isEmpty
                ? 'Add more colors to compare pairs.'
                : '$passing of ${pairs.length} color pairs pass WCAG AA for body text.',
            style: GoogleFonts.inter(
              color: INK,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (pairs.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Strongest pairings for text on a background:',
              style: GoogleFonts.inter(color: MUTED, fontSize: 12),
            ),
            const SizedBox(height: 12),
            for (final p in pairs.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.$1.color,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Aa',
                        style: GoogleFonts.inter(
                          color: p.$2.color,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#${p.$2.hex} on #${p.$1.hex}',
                            style: GoogleFonts.robotoMono(
                              color: INK,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                p.$3.ratioLabel,
                                style: GoogleFonts.inter(
                                  color: MUTED,
                                  fontSize: 12,
                                ),
                              ),
                              WcagBadge(label: 'AA', pass: p.$3.aaNormal),
                              WcagBadge(label: 'AAA', pass: p.$3.aaaNormal),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _VisionCard extends StatelessWidget {
  const _VisionCard({
    required this.palette,
    required this.vision,
    required this.onChanged,
  });

  final Palette palette;
  final VisionType vision;
  final ValueChanged<VisionType> onChanged;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  for (final c in palette.colors)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        color: simulateVision(c.color, vision),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final v in VisionType.values)
                ChoiceChip(
                  label: Text(v.label),
                  selected: v == vision,
                  showCheckmark: false,
                  labelStyle: GoogleFonts.inter(
                    color: v == vision ? Colors.white : INK,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  selectedColor: PRIMARY,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: v == vision ? PRIMARY : BORDER),
                  shape: const StadiumBorder(),
                  onSelected: (_) => onChanged(v),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${vision.description}. Simulations are approximate.',
            style: GoogleFonts.inter(color: MUTED, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _GradientCard extends StatelessWidget {
  const _GradientCard({required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    final css = cssGradient(palette);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 72,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                // LinearGradient needs at least two stops.
                colors: [
                  for (final c in palette.colors) c.color,
                  if (palette.colors.length == 1) palette.colors.first.color,
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  css,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.robotoMono(color: INK, fontSize: 12),
                ),
              ),
              IconButton(
                tooltip: 'Copy CSS gradient',
                onPressed: () =>
                    copyToClipboard(context, css, label: 'CSS gradient'),
                icon: const Icon(Icons.copy_rounded, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Palette title, naming-style chips and color.pizza attribution.
class _NamingHeader extends StatelessWidget {
  const _NamingHeader({
    required this.palette,
    required this.style,
    required this.loading,
    required this.onStyle,
  });

  final Palette palette;
  final NameStyle style;
  final bool loading;
  final ValueChanged<NameStyle> onStyle;

  @override
  Widget build(BuildContext context) {
    final fromPizza = style.list != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            palette.title != null && fromPizza
                ? '“${palette.title}”'
                : 'Your palette',
            key: ValueKey(palette.title),
            style: GoogleFonts.inter(
              color: PRIMARY,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: Text(
                fromPizza
                    ? '${style.description} · Names by color.pizza (MIT)'
                    : style.description,
                style: GoogleFonts.inter(color: MUTED, fontSize: 12),
              ),
            ),
            if (loading)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: MUTED),
              ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: nameStyles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final s = nameStyles[i];
              final selected = s.label == style.label;
              return ChoiceChip(
                label: Text(s.label),
                selected: selected,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                labelStyle: GoogleFonts.inter(
                  color: selected ? Colors.white : INK,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                selectedColor: PRIMARY,
                backgroundColor: Colors.white,
                side: BorderSide(color: selected ? PRIMARY : BORDER),
                shape: const StadiumBorder(),
                // Keep the selected chip enabled: a disabled chip dims its
                // label to an unreadable gray on the navy fill.
                onSelected: loading
                    ? null
                    : (_) {
                        if (!selected) onStyle(s);
                      },
              );
            },
          ),
        ),
        if (style.isClosestMatch) ...[
          const SizedBox(height: 8),
          Text(
            'These are the closest named colors, not exact matches. The '
            'ringed dot on each row shows the named color.',
            style: GoogleFonts.inter(color: MUTED, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
