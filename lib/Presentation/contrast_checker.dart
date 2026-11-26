import 'package:colorschema/core/utils/color_tools.dart';
import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:colorschema/widget/app_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Checks a text/background pair against WCAG 2.x contrast levels.
/// Works fully offline.
class ContrastCheckerPage extends StatefulWidget {
  const ContrastCheckerPage({super.key, this.initialBackground});

  final String? initialBackground;

  @override
  State<ContrastCheckerPage> createState() => _ContrastCheckerPageState();
}

class _ContrastCheckerPageState extends State<ContrastCheckerPage> {
  late final _fg = TextEditingController(text: '13262E');
  late final _bg = TextEditingController(
    text: widget.initialBackground ?? 'FAFAFC',
  );

  @override
  void initState() {
    super.initState();
    _fg.addListener(_refresh);
    _bg.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _fg.dispose();
    _bg.dispose();
    super.dispose();
  }

  /// Contrast target the fixes aim for: AA body (4.5), AAA body (7) or
  /// AA large text (3).
  double _target = 4.5;

  void _apply(TextEditingController controller, ContrastFix fix) {
    HapticFeedback.selectionClick();
    controller.text = fix.hex;
  }

  void _swap() {
    HapticFeedback.selectionClick();
    final f = _fg.text;
    _fg.text = _bg.text;
    _bg.text = f;
  }

  @override
  Widget build(BuildContext context) {
    final fgHex = HexColor.normalize(_fg.text);
    final bgHex = HexColor.normalize(_bg.text);
    final valid = fgHex != null && bgHex != null;
    final fg = valid ? HexColor.toColor(fgHex) : MUTED;
    final bg = valid ? HexColor.toColor(bgHex) : BORDER;
    final result = valid ? WcagResult(contrastRatio(fg, bg)) : null;

    return Scaffold(
      backgroundColor: SURFACE,
      appBar: AppBar(
        backgroundColor: SURFACE,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: PRIMARY),
        ),
        titleSpacing: 0,
        title: Text(
          'Contrast checker',
          style: GoogleFonts.inter(
            color: PRIMARY,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: BORDER),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Large heading',
                      style: GoogleFonts.inter(
                        color: fg,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Body text should be easy to read for everyone, '
                      'including people with low vision.',
                      style: GoogleFonts.inter(
                        color: fg,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _HexInput(label: 'Text', controller: _fg),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: IconButton(
                      tooltip: 'Swap colors',
                      onPressed: _swap,
                      icon: const Icon(Icons.swap_horiz_rounded),
                    ),
                  ),
                  Expanded(
                    child: _HexInput(label: 'Background', controller: _bg),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SurfaceCard(
                child: result == null
                    ? Text(
                        'Enter two valid hex codes to check contrast.',
                        style: GoogleFonts.inter(color: MUTED),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result.ratioLabel,
                            style: GoogleFonts.inter(
                              color: PRIMARY,
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Contrast ratio (WCAG 2.x)',
                            style: GoogleFonts.inter(
                              color: MUTED,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _LevelRow(
                            'Body text',
                            aa: result.aaNormal,
                            aaa: result.aaaNormal,
                            note: 'AA needs 4.5:1, AAA needs 7:1',
                          ),
                          const Divider(height: 24, color: BORDER),
                          _LevelRow(
                            'Large text (18pt+, or 14pt bold)',
                            aa: result.aaLarge,
                            aaa: result.aaaLarge,
                            note: 'AA needs 3:1, AAA needs 4.5:1',
                          ),
                        ],
                      ),
              ),
              if (result != null) ...[
                const SizedBox(height: 24),
                SectionLabel(
                  'Auto-fix',
                  trailing: SegmentedButton<double>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      selectedBackgroundColor: PRIMARY,
                      selectedForegroundColor: Colors.white,
                      foregroundColor: INK,
                      side: const BorderSide(color: BORDER),
                      textStyle: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    segments: const [
                      ButtonSegment(value: 3, label: Text('Large')),
                      ButtonSegment(value: 4.5, label: Text('AA')),
                      ButtonSegment(value: 7, label: Text('AAA')),
                    ],
                    selected: {_target},
                    onSelectionChanged: (v) =>
                        setState(() => _target = v.first),
                  ),
                ),
                const SizedBox(height: 10),
                if (result.ratio >= _target)
                  SurfaceCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF047857),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'This pair already meets the '
                            '${_target.toStringAsFixed(_target % 1 == 0 ? 0 : 1)}:1 target.',
                            style: GoogleFonts.inter(color: INK, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  _FixTile(
                    title: 'Adjust text color',
                    fix: accessibleVariant(fg, bg, target: _target),
                    original: fg,
                    previewFg: (c) => c,
                    previewBg: (_) => bg,
                    onApply: (f) => _apply(_fg, f),
                  ),
                  const SizedBox(height: 10),
                  _FixTile(
                    title: 'Adjust background',
                    fix: accessibleVariant(bg, fg, target: _target),
                    original: bg,
                    previewFg: (_) => fg,
                    previewBg: (c) => c,
                    onApply: (f) => _apply(_bg, f),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Fixes keep the hue and saturation and change only '
                    'lightness, by the smallest amount that reaches the target.',
                    style: GoogleFonts.inter(color: MUTED, fontSize: 12),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HexInput extends StatelessWidget {
  const _HexInput({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final hex = HexColor.normalize(controller.text);
    return TextField(
      controller: controller,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
        LengthLimitingTextInputFormatter(6),
      ],
      style: GoogleFonts.robotoMono(
        color: PRIMARY,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(color: MUTED),
        prefixText: '#',
        prefixStyle: GoogleFonts.robotoMono(color: MUTED, fontSize: 16),
        suffixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: hex == null ? Colors.transparent : HexColor.toColor(hex),
              shape: BoxShape.circle,
              border: Border.all(color: BORDER),
            ),
            child: const SizedBox(width: 20, height: 20),
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BORDER),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: PRIMARY, width: 1.6),
        ),
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow(
    this.title, {
    required this.aa,
    required this.aaa,
    required this.note,
  });

  final String title, note;
  final bool aa, aaa;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  color: INK,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(note, style: GoogleFonts.inter(color: MUTED, fontSize: 12)),
            ],
          ),
        ),
        WcagBadge(label: 'AA', pass: aa),
        const SizedBox(width: 6),
        WcagBadge(label: 'AAA', pass: aaa),
      ],
    );
  }
}

class _FixTile extends StatelessWidget {
  const _FixTile({
    required this.title,
    required this.fix,
    required this.original,
    required this.previewFg,
    required this.previewBg,
    required this.onApply,
  });

  final String title;
  final ContrastFix? fix;
  final Color original;
  final Color Function(Color) previewFg, previewBg;
  final ValueChanged<ContrastFix> onApply;

  @override
  Widget build(BuildContext context) {
    final f = fix;
    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: previewBg(f?.color ?? original),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: BORDER),
            ),
            child: Text(
              'Aa',
              style: GoogleFonts.inter(
                color: previewFg(f?.color ?? original),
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
                  title,
                  style: GoogleFonts.inter(
                    color: INK,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  f == null
                      ? 'No shade of this hue reaches the target.'
                      : '#${hexOf(original)} \u2192 #${f.hex} \u00b7 '
                            '${f.ratio.toStringAsFixed(2)}:1',
                  style: GoogleFonts.robotoMono(color: MUTED, fontSize: 12),
                ),
              ],
            ),
          ),
          if (f != null)
            TextButton(
              onPressed: () => onApply(f),
              style: TextButton.styleFrom(foregroundColor: PRIMARY),
              child: const Text('Apply'),
            ),
        ],
      ),
    );
  }
}
