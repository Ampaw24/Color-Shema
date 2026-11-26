import 'package:colorschema/Presentation/Login-SignUp/widget/socialcard.widget.dart';
import 'package:colorschema/Presentation/homepage.dart';
import 'package:colorschema/core/utils/colors.utils.dart';
import 'package:colorschema/core/utils/image.utils.dart';
import 'package:colorschema/core/utils/strings.utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String? _activeProvider;

  Future<void> _handleSocialLogin(String provider, String providerName) async {
    if (_activeProvider != null) return;

    setState(() => _activeProvider = provider);
    HapticFeedback.lightImpact();

    // Simulate modern OAuth2 social authentication handshake
    await Future.delayed(const Duration(milliseconds: 650));

    if (!mounted) return;

    setState(() => _activeProvider = null);

    // Show welcoming toast / snackbar
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PRIMARY,
        elevation: 6,
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: SECONDARY.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                provider == 'guest'
                    ? 'Exploring Color Schema as Guest'
                    : 'Signed in with $providerName. Welcome!',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    // Navigate to HomePage
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Brand Header Row
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: PRIMARY.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              AppImages.logo,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Color Schema',
                                style: GoogleFonts.inter(
                                  color: PRIMARY,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: SECONDARY,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'PALETTE STUDIO',
                                    style: GoogleFonts.inter(
                                      color: const Color(0xFF64748B),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Interactive Color Palette Showcase Hero
                      const PaletteShowcaseCard(),

                      const SizedBox(height: 28),

                      // Hero Heading & Subtitle
                      Text(
                        SOCIAL_LOGIN_TITLE,
                        style: GoogleFonts.inter(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: PRIMARY,
                          letterSpacing: -0.6,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        SOCIAL_LOGIN_SUBTITLE,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF64748B),
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Social Login Options Stack
                      SocialLoginButton(
                        label: SOCIAL_GOOGLE_BUTTON,
                        iconWidget: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.asset(
                            AppImages.googleIcon,
                            width: 22,
                            height: 22,
                            fit: BoxFit.contain,
                          ),
                        ),
                        backgroundColor: Colors.white,
                        textColor: const Color(0xFF1E293B),
                        borderColor: const Color(0xFFE2E8F0),
                        isLoading: _activeProvider == 'google',
                        onPressed: _activeProvider != null
                            ? null
                            : () => _handleSocialLogin('google', 'Google'),
                      ),

                      const SizedBox(height: 12),

                      SocialLoginButton(
                        label: SOCIAL_APPLE_BUTTON,
                        iconWidget: const Icon(
                          Icons.apple,
                          color: Colors.white,
                          size: 24,
                        ),
                        backgroundColor: const Color(0xFF0F172A),
                        textColor: Colors.white,
                        borderColor: null,
                        isLoading: _activeProvider == 'apple',
                        onPressed: _activeProvider != null
                            ? null
                            : () => _handleSocialLogin('apple', 'Apple'),
                      ),

                      const SizedBox(height: 12),

                      SocialLoginButton(
                        label: SOCIAL_FACEBOOK_BUTTON,
                        iconWidget: Image.asset(
                          AppImages.facebookIcon,
                          width: 22,
                          height: 22,
                          fit: BoxFit.contain,
                        ),
                        backgroundColor: Colors.white,
                        textColor: const Color(0xFF1E293B),
                        borderColor: const Color(0xFFE2E8F0),
                        isLoading: _activeProvider == 'facebook',
                        onPressed: _activeProvider != null
                            ? null
                            : () => _handleSocialLogin('facebook', 'Facebook'),
                      ),

                      const SizedBox(height: 20),

                      // Elegant Divider
                      Row(
                        children: [
                          const Expanded(
                            child: Divider(
                              color: Color(0xFFE2E8F0),
                              thickness: 1,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              SOCIAL_DIVIDER_TEXT,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                          const Expanded(
                            child: Divider(
                              color: Color(0xFFE2E8F0),
                              thickness: 1,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Guest / Instant Explore Option
                      SocialLoginButton(
                        label: SOCIAL_GUEST_BUTTON,
                        iconWidget: const Icon(
                          Icons.auto_awesome_rounded,
                          color: SECONDARY,
                          size: 20,
                        ),
                        backgroundColor: SECONDARY.withValues(alpha: 0.08),
                        textColor: PRIMARY,
                        borderColor: SECONDARY.withValues(alpha: 0.3),
                        isLoading: _activeProvider == 'guest',
                        onPressed: _activeProvider != null
                            ? null
                            : () => _handleSocialLogin('guest', 'Guest'),
                      ),

                      const SizedBox(height: 28),

                      // Security & Trust Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              SOCIAL_SECURITY_BADGE,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Terms & Policy Notice
                      Center(
                        child: Text(
                          SOCIAL_TERMS_TEXT,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: const Color(0xFF94A3B8),
                            height: 1.4,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
