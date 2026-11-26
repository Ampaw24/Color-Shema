import 'dart:async';

import 'package:colorschema/core/Network/networkhelper.dart';
import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/core/utils/hex.utils.dart';
import 'package:colorschema/core/utils/image.utils.dart';
import 'package:colorschema/module/slectordata.dart';
import 'package:colorschema/widget/app_feedback.dart';
import 'package:colorschema/widget/scheme_mode_card.dart';
import 'package:colorschema/widget/seed_preview_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'contrast_checker.dart';
import 'loadingpage.dart';
import 'saved_palettes.dart';

const _kSurface = SURFACE;
const _kBorder = BORDER;
const _kMuted = MUTED;
const _kMinColors = 3, _kMaxColors = 8;

/// Curated seed colors offered as one-tap starting points.
const _quickPicks = <String>[
  'FF6700',
  '13262E',
  '0047AB',
  '00897B',
  '2E7D32',
  'FFC107',
  'E91E63',
  '6A1B9A',
  'D32F2F',
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _hexController = TextEditingController(text: _quickPicks.first);
  final _hexFocus = FocusNode();
  SchemeMode _mode = schemeModes.firstWhere((m) => m.apiValue == 'triad');
  int _count = 5;

  // Color names from The Color API `/id` endpoint, keyed by normalized hex.
  final Map<String, String> _names = {};
  final Set<String> _nameLookupsFailed = {};
  Timer? _nameDebounce;

  String? get _hex => HexColor.normalize(_hexController.text);

  @override
  void initState() {
    super.initState();
    _hexController.addListener(_onHexChanged);
    _hexFocus.addListener(() => setState(() {}));
    _lookupName();
  }

  @override
  void dispose() {
    _nameDebounce?.cancel();
    _hexController.dispose();
    _hexFocus.dispose();
    super.dispose();
  }

  void _onHexChanged() {
    setState(() {});
    _nameDebounce?.cancel();
    _nameDebounce = Timer(const Duration(milliseconds: 450), _lookupName);
  }

  Future<void> _lookupName() async {
    final hex = _hex;
    if (hex == null ||
        _names.containsKey(hex) ||
        _nameLookupsFailed.contains(hex)) {
      return;
    }
    try {
      final url = Uri.https('www.thecolorapi.com', '/id', {'hex': hex});
      final data = await NetworkHelper(url: url.toString()).getData();
      final name = data is Map && data['name'] is Map
          ? data['name']['value']
          : null;
      if (!mounted) return;
      setState(() {
        if (name is String && name.isNotEmpty) {
          _names[hex] = name;
        } else {
          _nameLookupsFailed.add(hex);
        }
      });
    } catch (e) {
      debugPrint('Color name lookup failed: $e');
      if (mounted) setState(() => _nameLookupsFailed.add(hex));
    }
  }

  void _setHex(String hex) {
    HapticFeedback.selectionClick();
    _hexController.value = TextEditingValue(
      text: hex,
      selection: TextSelection.collapsed(offset: hex.length),
    );
  }

  Future<void> _pasteHex() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final hex = HexColor.normalize(data?.text ?? '');
    if (!mounted) return;
    if (hex == null) {
      showAppMessage(context, "Your clipboard doesn't contain a hex color.");
      return;
    }
    _setHex(hex);
  }

  Future<void> _generate() async {
    final hex = _hex;
    if (hex == null) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            LoadingPage(colorcode: hex, mode: _mode.apiValue, count: _count),
      ),
    );
  }

  void _openPage(Widget page) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final hex = _hex;
    final seed = hex == null ? null : HexColor.toColor(hex);
    final isLoadingName =
        hex != null &&
        !_names.containsKey(hex) &&
        !_nameLookupsFailed.contains(hex);
    final showError =
        hex == null && _hexController.text.isNotEmpty && !_hexFocus.hasFocus;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return Scaffold(
      backgroundColor: _kSurface,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                _Header(
                  greeting: _greeting(),
                  onContrast: () =>
                      _openPage(ContrastCheckerPage(initialBackground: hex)),
                  onSaved: () => _openPage(const SavedPalettesPage()),
                ),
                const SizedBox(height: 24),
                Text(
                  'Build your palette',
                  style: GoogleFonts.inter(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: PRIMARY,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Pick a seed color and a harmony rule. We'll generate a "
                  'matching scheme for you.',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: _kMuted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SeedPreviewCard(
                  hex: hex,
                  name: hex == null ? null : _names[hex],
                  isLoadingName: isLoadingName,
                  onShuffle: () => _setHex(HexColor.random()),
                ),
                const SizedBox(height: 16),
                _HexField(
                  controller: _hexController,
                  focusNode: _hexFocus,
                  showError: showError,
                  onPaste: _pasteHex,
                  onSubmitted: _generate,
                ),
                const SizedBox(height: 20),
                const _SectionLabel('Quick picks'),
                const SizedBox(height: 10),
                SizedBox(
                  height: 48,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _quickPicks.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) => _QuickPick(
                      hex: _quickPicks[i],
                      selected: _quickPicks[i] == hex,
                      onTap: () => _setHex(_quickPicks[i]),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _SectionLabel('Harmony', trailing: _mode.label),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: schemeModes.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 70 + 40 * textScale,
                  ),
                  itemBuilder: (context, i) {
                    final mode = schemeModes[i];
                    return SchemeModeCard(
                      mode: mode,
                      seed: seed,
                      selected: mode.apiValue == _mode.apiValue,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _mode = mode);
                      },
                    );
                  },
                ),
                const SizedBox(height: 20),
                _CountStepper(
                  count: _count,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _count = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: _kMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Previews are approximate. Your final palette comes '
                        'from The Color API, and Quad always returns at least '
                        '5 colors.',
                        style: GoogleFonts.inter(fontSize: 12, color: _kMuted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _GenerateBar(
        modeLabel: _mode.label,
        onPressed: hex == null ? null : _generate,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.greeting,
    required this.onContrast,
    required this.onSaved,
  });

  final String greeting;
  final VoidCallback onContrast, onSaved;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder, width: 1.2),
          ),
          child: Image.asset(AppImages.logo, fit: BoxFit.contain),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: GoogleFonts.inter(
                  color: _kMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Color Schema',
                style: GoogleFonts.inter(
                  color: PRIMARY,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
        _HeaderAction(
          icon: Icons.contrast_rounded,
          tooltip: 'Contrast checker',
          onPressed: onContrast,
        ),
        const SizedBox(width: 8),
        _HeaderAction(
          icon: Icons.bookmarks_outlined,
          tooltip: 'Saved palettes',
          onPressed: onSaved,
        ),
      ],
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _kBorder),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: PRIMARY, size: 22),
      ),
    );
  }
}

class _CountStepper extends StatelessWidget {
  const _CountStepper({required this.count, required this.onChanged});

  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Colors in palette',
              style: GoogleFonts.inter(
                color: INK,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Fewer colors',
            onPressed: count > _kMinColors ? () => onChanged(count - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              semanticsLabel: '$count colors',
              style: GoogleFonts.inter(
                color: PRIMARY,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'More colors',
            onPressed: count < _kMaxColors ? () => onChanged(count + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text.toUpperCase(),
          style: GoogleFonts.inter(
            color: _kMuted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
        const Spacer(),
        if (trailing != null)
          Text(
            trailing!,
            style: GoogleFonts.inter(
              color: PRIMARY,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

class _HexField extends StatelessWidget {
  const _HexField({
    required this.controller,
    required this.focusNode,
    required this.showError,
    required this.onPaste,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool showError;
  final VoidCallback onPaste;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: controller,
      focusNode: focusNode,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onSubmitted(),
      inputFormatters: [
        // Pasting "#0047ab" keeps only the hex digits; "#" is shown as prefix.
        FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
        LengthLimitingTextInputFormatter(6),
        _UpperCaseFormatter(),
      ],
      style: GoogleFonts.robotoMono(
        color: PRIMARY,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.5,
      ),
      decoration: InputDecoration(
        labelText: 'Hex code',
        labelStyle: GoogleFonts.inter(color: _kMuted),
        hintText: '0047AB',
        hintStyle: GoogleFonts.robotoMono(color: _kBorder, fontSize: 18),
        helperText: showError ? null : '3 or 6 digits, like 0047AB or F60',
        helperStyle: GoogleFonts.inter(color: _kMuted, fontSize: 12),
        errorStyle: GoogleFonts.inter(color: Colors.red.shade700, fontSize: 12),
        errorText: showError
            ? "That isn't a complete hex code. Use 3 or 6 digits."
            : null,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Text(
            '#',
            style: GoogleFonts.robotoMono(
              color: _kMuted,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: IconButton(
          tooltip: 'Paste from clipboard',
          onPressed: onPaste,
          icon: const Icon(Icons.content_paste_rounded, color: _kMuted),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        enabledBorder: border(_kBorder),
        focusedBorder: border(PRIMARY, 1.6),
        errorBorder: border(Colors.red.shade400),
        focusedErrorBorder: border(Colors.red.shade400, 1.6),
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}

class _QuickPick extends StatelessWidget {
  const _QuickPick({
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String hex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Use color $hex',
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? PRIMARY : _kBorder,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: HexColor.toColor(hex),
            ),
          ),
        ),
      ),
    );
  }
}

class _GenerateBar extends StatelessWidget {
  const _GenerateBar({required this.modeLabel, required this.onPressed});

  final String modeLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _kSurface,
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  onPressed: onPressed,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                  label: Text(
                    'Generate $modeLabel palette',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: PRIMARY,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: PRIMARY.withValues(alpha: 0.2),
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
