import 'package:flutter/material.dart';
import '../../models/discovery_connect_models.dart';
import 'basic_profile_page.dart';
import 'email_entry_page.dart';
import 'phone_entry_page.dart';
import 'sign_in_page.dart';
import 'unified_auth_flow.dart';

class LandingPage extends StatelessWidget {
  final VoidCallback? onSignIn;
  final void Function(OnboardingProfileData)? onComplete;

  const LandingPage({
    super.key,
    this.onSignIn,
    this.onComplete,
  });

  void _handleSocialAuth(BuildContext context, String provider) {
    showSystemAccountPicker(
      context,
      provider: provider,
      onAccountSelected: (SystemAccount acc) {
        final label = provider == 'apple' ? 'Apple' : 'Google';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Continuing with $label as ${acc.email}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BasicProfilePage(
              initialEmail: acc.email,
              initialFirstName: acc.firstName,
              initialLastName: acc.lastName,
              initialAvatar: acc.avatarUrl,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final scaffoldBg = isDark ? const Color(0xFF0B0B0F) : theme.scaffoldBackgroundColor;
    final titleColor = isDark ? Colors.white : const Color(0xFF181A24);
    final subtitleColor = isDark ? Colors.grey[400]! : Colors.grey.shade600;
    final secondaryBtnBg = isDark ? const Color(0xFF16161D) : Colors.white;
    final secondaryBtnText = isDark ? Colors.white : const Color(0xFF181A24);
    final socialBorderColor = isDark ? Colors.white12 : Colors.grey.shade300;

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Stack(
        children: [
          if (isDark) ...[
            Positioned.fill(
              child: Image.asset(
                'assets/images/landing_bg.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -0.35),
                      radius: 1.2,
                      colors: [Color(0xFF4A0E22), Color(0xFF0B0B0F)],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.25),
                      const Color(0xFF0B0B0F).withOpacity(0.86),
                      const Color(0xFF0B0B0F),
                    ],
                  ),
                ),
              ),
            ),
          ] else
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFEEF3),
                      Color(0xFFFAFAFC),
                      Colors.white,
                    ],
                  ),
                ),
              ),
            ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 48).clamp(0.0, double.infinity),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(height: 16),
                        Column(
                          children: [
                            Container(
                              width: 124,
                              height: 124,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFF2E55), Color(0xFFFF6B8B)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFF2E55).withOpacity(0.5),
                                    blurRadius: 28,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/younme_logo.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.favorite_rounded,
                                    color: Colors.white,
                                    size: 46,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'YoUnMe',
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Where real vibes meet real people',
                              style: TextStyle(color: subtitleColor, fontSize: 15),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        Column(
                          children: [
                            // 1st Option: Continue with Email
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EmailEntryPage(),
                                  ),
                                );
                              },
                              child: Container(
                                width: double.infinity,
                                height: 56,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFFF2E55), Color(0xFFFF5E7E)],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFF2E55).withOpacity(0.35),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.email_rounded, color: Colors.white, size: 22),
                                    SizedBox(width: 10),
                                    Text(
                                      'Continue with Email',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // 2nd Option: Continue with Mobile Number
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: secondaryBtnText,
                                  backgroundColor: secondaryBtnBg,
                                  side: const BorderSide(color: Color(0xFFFF2E55), width: 1.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                icon: const Icon(Icons.phone_iphone_rounded,
                                    color: Color(0xFFFF2E55), size: 22),
                                label: const Text(
                                  'Continue with Mobile Number',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const PhoneEntryPage(startedWithEmail: false),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Google & Apple SSO Signup Buttons
                            Row(
                              children: [
                                Expanded(
                                  child: _socialBox(
                                    icon: Icons.g_mobiledata_rounded,
                                    label: 'Google',
                                    bgColor: secondaryBtnBg,
                                    fgColor: secondaryBtnText,
                                    borderColor: socialBorderColor,
                                    onTap: () => _handleSocialAuth(context, 'google'),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: _socialBox(
                                    icon: Icons.apple_rounded,
                                    label: 'Apple',
                                    bgColor: secondaryBtnBg,
                                    fgColor: secondaryBtnText,
                                    borderColor: socialBorderColor,
                                    onTap: () => _handleSocialAuth(context, 'apple'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Sign In Option
                            GestureDetector(
                              onTap: () {
                                if (onSignIn != null) {
                                  onSignIn!();
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const SignInPage()),
                                  );
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
                                decoration: BoxDecoration(
                                  color: secondaryBtnBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFFF2E55).withOpacity(0.45),
                                    width: 1.2,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Already have an account? ',
                                      style: TextStyle(
                                        color: isDark ? Colors.white70 : Colors.grey.shade700,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const Text(
                                      'Sign In',
                                      style: TextStyle(
                                        color: Color(0xFFFF2E55),
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Color(0xFFFF2E55),
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _socialBox({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color fgColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: fgColor,
          backgroundColor: bgColor,
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: Icon(icon, size: 24),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        onPressed: onTap,
      ),
    );
  }
}
