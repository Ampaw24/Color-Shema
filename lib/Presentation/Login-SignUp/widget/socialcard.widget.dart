import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/utils/image.utils.dart';

/// A modern, tactile social login button with built-in loading indicator,
/// haptic feedback, and responsive styling.
class SocialLoginButton extends StatefulWidget {
  const SocialLoginButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.iconWidget,
    this.backgroundColor = Colors.white,
    this.textColor = const Color(0xFF1E293B),
    this.borderColor = const Color(0xFFE2E8F0),
    this.isLoading = false,
    this.height = 54.0,
  });

  final String label;
  final Widget? iconWidget;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final bool isLoading;
  final double height;

  @override
  State<SocialLoginButton> createState() => _SocialLoginButtonState();
}

class _SocialLoginButtonState extends State<SocialLoginButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null && !widget.isLoading;

    return AnimatedScale(
      scale: _isPressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOutCubic,
      child: Container(
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: widget.borderColor != null
              ? Border.all(color: widget.borderColor!, width: 1.2)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onHighlightChanged: (highlighted) {
              if (enabled) {
                setState(() => _isPressed = highlighted);
              }
            },
            onTap: enabled
                ? () {
                    HapticFeedback.lightImpact();
                    widget.onPressed?.call();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: widget.isLoading
                      ? SizedBox(
                          key: const ValueKey('loading'),
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              widget.textColor,
                            ),
                          ),
                        )
                      : Row(
                          key: const ValueKey('content'),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.iconWidget != null) ...[
                              widget.iconWidget!,
                              const SizedBox(width: 14),
                            ],
                            Flexible(
                              child: Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  color: widget.textColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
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

/// An interactive, animated palette showcase card representing the Color Schema app.
class PaletteShowcaseCard extends StatefulWidget {
  const PaletteShowcaseCard({super.key});

  @override
  State<PaletteShowcaseCard> createState() => _PaletteShowcaseCardState();
}

class _PaletteShowcaseCardState extends State<PaletteShowcaseCard> {
  int _activePaletteIndex = 0;

  static const List<Map<String, dynamic>> _presetPalettes = [
    {
      'title': 'Sunset Harmony',
      'colors': [
        Color(0xff13262E),
        Color(0xFFFF6700),
        Color(0xFF2EC4B6),
        Color(0xFFF4A261),
        Color(0xFFE76F51),
      ],
      'names': ['Deep Slate', 'Flame', 'Mint', 'Amber', 'Coral'],
    },
    {
      'title': 'Oceanic Twilight',
      'colors': [
        Color(0xFF0F172A),
        Color(0xFF0284C7),
        Color(0xFF38BDF8),
        Color(0xFF818CF8),
        Color(0xFFC084FC),
      ],
      'names': ['Midnight', 'Ocean', 'Sky', 'Indigo', 'Lavender'],
    },
    {
      'title': 'Emerald Garden',
      'colors': [
        Color(0xFF064E3B),
        Color(0xFF10B981),
        Color(0xFF34D399),
        Color(0xFFA7F3D0),
        Color(0xFFFDE68A),
      ],
      'names': ['Forest', 'Emerald', 'Mint', 'Dew', 'Sunlight'],
    },
  ];

  void _cyclePalette() {
    HapticFeedback.selectionClick();
    setState(() {
      _activePaletteIndex = (_activePaletteIndex + 1) % _presetPalettes.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = _presetPalettes[_activePaletteIndex];
    final List<Color> colors = palette['colors'] as List<Color>;
    final List<String> names = palette['names'] as List<String>;
    final String title = palette['title'] as String;

    return GestureDetector(
      onTap: _cyclePalette,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: PRIMARY.withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Flexible lets long titles ellipsize instead of overflowing.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: PRIMARY.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: SECONDARY,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: PRIMARY,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Tap to shuffle',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.sync_rounded, size: 14, color: Colors.grey.shade500),
              ],
            ),
            const SizedBox(height: 14),
            // Palette swatches row
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 52,
                child: Row(
                  children: List.generate(colors.length, (index) {
                    return Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        color: colors[index],
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              names[index].substring(0, 1),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: colors[index].computeLuminance() > 0.5
                                    ? Colors.black54
                                    : Colors.white70,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Upgraded SocialsCard component maintained for backward compatibility,
/// providing modern Google and Facebook triggers.
class SocialsCard extends StatelessWidget {
  const SocialsCard({
    super.key,
    required this.size,
    this.onGooglePressed,
    this.onFacebookPressed,
    this.activeProvider,
  });

  final Size size;
  final VoidCallback? onGooglePressed;
  final VoidCallback? onFacebookPressed;
  final String? activeProvider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SocialLoginButton(
          label: 'Continue with Google',
          iconWidget: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.asset(
              AppImages.googleIcon,
              width: 22,
              height: 22,
              fit: BoxFit.contain,
            ),
          ),
          isLoading: activeProvider == 'google',
          onPressed: onGooglePressed,
        ),
        const SizedBox(height: 12),
        SocialLoginButton(
          label: 'Continue with Facebook',
          iconWidget: Image.asset(
            AppImages.facebookIcon,
            width: 22,
            height: 22,
            fit: BoxFit.contain,
          ),
          isLoading: activeProvider == 'facebook',
          onPressed: onFacebookPressed,
        ),
      ],
    );
  }
}
