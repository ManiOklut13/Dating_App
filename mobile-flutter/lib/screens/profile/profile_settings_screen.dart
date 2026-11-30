import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/app_data_service.dart';
import '../../services/app_state_provider.dart';
import '../../services/theme_provider.dart';
import '../../services/theme_service.dart';
import 'profile_models.dart';
import 'profile_settings_details.dart';

/// Full-screen settings hub opened from the gear icon in the Profile header.
/// Every row opens a local, working view — no decorative dead ends.
class ProfileSettingsScreen extends ConsumerWidget {
  const ProfileSettingsScreen({super.key});

  void _shareProfileLink(BuildContext context) {
    final handle = AppDataService.instance.userProfile.name.toLowerCase();
    Clipboard.setData(ClipboardData(text: 'https://younme.app/u/$handle'));
    notify(context, 'Profile link copied to clipboard');
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final theme = context.appTheme;
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: theme.borderSubtle),
        ),
        title: const Text(
          'Log out?',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'You will need to sign in again to see your matches and chats.',
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: theme.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: theme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Logout',
              style: TextStyle(
                color: ProfilePalette.danger,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !context.mounted) return;

    // Existing auth state lives in app_state_provider; we only read it.
    ref.read(appStateProvider.notifier)
      ..setAuthenticated(false)
      ..setAuthScreen(AuthScreen.splash);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.appTheme;
    final themeMode = YoUnMeThemeScope.of(context).themeMode;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.textPrimary, size: 21),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Settings',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
            color: theme.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const SettingsSectionLabel('Appearance'),
          AppearanceSettingsCard(currentMode: themeMode),
          const SizedBox(height: 18),
          const SettingsSectionLabel('Profile'),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.visibility_outlined,
                color: ProfilePalette.cyan,
                title: 'Preview Public Card',
                subtitle: 'See your profile as matches do',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PublicProfilePreviewScreen(),
                  ),
                ),
              ),
              const SettingsDivider(),
              SettingsRow(
                icon: Icons.share_outlined,
                color: ProfilePalette.gold,
                title: 'Share Profile Link',
                subtitle: 'Copy a link to your profile',
                onTap: () => _shareProfileLink(context),
              ),
              const SettingsDivider(),
              SettingsRow(
                icon: Icons.photo_library_outlined,
                color: ProfilePalette.pink,
                title: 'Photo Visibility',
                subtitle: 'Control who can see your photos',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PhotoVisibilityScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SettingsSectionLabel('Privacy & Account'),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: Icons.lock_outline,
                color: ProfilePalette.pink,
                title: 'Privacy & Safety',
                subtitle: 'Blocking, reporting and safety tools',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PrivacySafetyScreen(),
                  ),
                ),
              ),
              const SettingsDivider(),
              SettingsRow(
                icon: Icons.notifications_outlined,
                color: ProfilePalette.purple,
                title: 'Notifications',
                subtitle: 'Matches, messages and date reminders',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsSettingsScreen(),
                  ),
                ),
              ),
              const SettingsDivider(),
              SettingsRow(
                icon: Icons.security,
                color: ProfilePalette.green,
                title: 'Security & Account',
                subtitle: 'Login, devices and verification',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SecurityAccountScreen(),
                  ),
                ),
              ),
              const SettingsDivider(),
              SettingsRow(
                icon: Icons.help_outline,
                color: ProfilePalette.cyan,
                title: 'Help & Support',
                subtitle: 'FAQs and contact the YoUnMe team',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const HelpSupportScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Logout sits on its own, below Help & Support.
          Container(
            decoration: BoxDecoration(
              color: ProfilePalette.danger.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: ProfilePalette.danger.withValues(alpha: 0.32),
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _confirmLogout(context, ref),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: ProfilePalette.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: ProfilePalette.danger.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Icon(Icons.logout,
                          size: 17, color: ProfilePalette.danger),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Logout',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: ProfilePalette.danger,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Sign out of your YoUnMe account',
                            style: TextStyle(
                              fontSize: 11,
                              color: ProfilePalette.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right,
                        size: 18,
                        color: ProfilePalette.danger.withValues(alpha: 0.8)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'YoUnMe · v1.0.0',
              style: TextStyle(fontSize: 11, color: theme.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileThemePreference {
  ProfileThemePreference._();

  static final FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _key = 'younme.appearance.theme_mode';

  static Future<ThemeMode?> read() async {
    try {
      return _fromValue(await _storage.read(key: _key));
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(ThemeMode mode) async {
    try {
      await _storage.write(key: _key, value: _toValue(mode));
    } catch (_) {}
  }

  static String _toValue(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.light:
        return 'light';
      case ThemeMode.system:
        return 'system';
    }
  }

  static ThemeMode? _fromValue(String? value) {
    switch (value) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      default:
        return null;
    }
  }
}

class AppearanceSettingsCard extends ConsumerStatefulWidget {
  final ThemeMode currentMode;

  const AppearanceSettingsCard({super.key, required this.currentMode});

  @override
  ConsumerState<AppearanceSettingsCard> createState() =>
      _AppearanceSettingsCardState();
}

class _AppearanceSettingsCardState
    extends ConsumerState<AppearanceSettingsCard> {
  static const List<_ThemeOption> _options = <_ThemeOption>[
    _ThemeOption(
      mode: ThemeMode.dark,
      title: 'Dark',
      caption: 'Cyber Luxe',
      icon: Icons.dark_mode_outlined,
    ),
    _ThemeOption(
      mode: ThemeMode.light,
      title: 'Light',
      caption: 'Warm & clean',
      icon: Icons.light_mode_outlined,
    ),
    _ThemeOption(
      mode: ThemeMode.system,
      title: 'System',
      caption: 'Default · device',
      icon: Icons.settings_outlined,
    ),
  ];

  late ThemeMode _selectedMode;

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.currentMode;
  }

  @override
  void didUpdateWidget(covariant AppearanceSettingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentMode != oldWidget.currentMode &&
        _selectedMode == oldWidget.currentMode) {
      _selectedMode = widget.currentMode;
    }
  }

  Future<void> _applySelection() async {
    final mode = _selectedMode;
    YoUnMeThemeScope.of(context).setThemeMode(mode);
    await ProfileThemePreference.save(mode);
    if (!mounted) return;
    notify(context, '${_modeName(mode)} theme applied');
  }

  String _modeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.system:
        return 'System';
    }
  }

  String _behaviorText(ThemeMode mode, Brightness platformBrightness) {
    switch (mode) {
      case ThemeMode.dark:
        return 'Dark keeps the Cyber Luxe palette active on every screen.';
      case ThemeMode.light:
        return 'Light uses warm cream surfaces and darker text for bright rooms.';
      case ThemeMode.system:
        final current =
            platformBrightness == Brightness.dark ? 'dark' : 'light';
        return 'System follows your device automatically. Your device is '
            'currently $current.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final appliedMode = widget.currentMode;

    return Container(
      decoration: BoxDecoration(
        color: theme.bgCard.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: ProfilePalette.magenta.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        ProfilePalette.purple.withValues(alpha: 0.28),
                        ProfilePalette.pink.withValues(alpha: 0.16),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: ProfilePalette.purple.withValues(alpha: 0.42),
                    ),
                  ),
                  child: const Icon(
                    Icons.palette_outlined,
                    size: 19,
                    color: ProfilePalette.pink,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'App Appearance',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Choose how YoUnMe looks on this device',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            // ── Compact 3-button horizontal theme selector ──────────────────
            IntrinsicHeight(
              child: Row(
                children: [
                  for (int i = 0; i < _options.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _CompactThemePill(
                        option: _options[i],
                        selected: _selectedMode == _options[i].mode,
                        applied: appliedMode == _options[i].mode,
                        onTap: () {
                          setState(() => _selectedMode = _options[i].mode);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            SettingsInfoNote(
              icon: Icons.info_outline,
              color: ProfilePalette.pink,
              text: _behaviorText(_selectedMode, platformBrightness),
            ),
            const SizedBox(height: 12),
            _ApplyThemeButton(onTap: _applySelection),
          ],
        ),
      ),
    );
  }
}

class _ThemeOption {
  final ThemeMode mode;
  final String title;
  final String caption;
  final IconData icon;

  const _ThemeOption({
    required this.mode,
    required this.title,
    required this.caption,
    required this.icon,
  });
}

/// Compact horizontal pill button for quick theme selection.
/// Shows icon + label in one row; uses pink accent when selected,
/// a small green dot when this mode is the currently applied theme.
class _CompactThemePill extends StatelessWidget {
  final _ThemeOption option;
  final bool selected;
  final bool applied;
  final VoidCallback onTap;

  const _CompactThemePill({
    required this.option,
    required this.selected,
    required this.applied,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;
    final accentColor = ProfilePalette.pink;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      height: 36,
      decoration: BoxDecoration(
        color: selected
            ? accentColor.withValues(alpha: 0.14)
            : theme.bgElevated.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected
              ? accentColor
              : theme.borderSubtle.withValues(alpha: 0.85),
          width: selected ? 1.5 : 1.0,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.max,
              children: [
                Icon(
                  option.icon,
                  size: 13,
                  color: selected ? accentColor : theme.textSecondary,
                ),
                const SizedBox(width: 5),
                Text(
                  option.mode == ThemeMode.system
                      ? 'System'
                      : option.title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? accentColor : theme.textSecondary,
                  ),
                ),
                if (applied) ...[
                  const SizedBox(width: 5),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: ProfilePalette.green,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearanceOptionTile extends StatelessWidget {
  final _ThemeOption option;
  final bool selected;
  final bool applied;
  final VoidCallback onTap;

  const _AppearanceOptionTile({
    required this.option,
    required this.selected,
    required this.applied,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected
            ? ProfilePalette.pink.withValues(alpha: 0.1)
            : theme.bgElevated.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? ProfilePalette.pink
              : theme.borderSubtle.withValues(alpha: 0.9),
          width: selected ? 1.6 : 1,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: ProfilePalette.pink.withValues(alpha: 0.2),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      option.icon,
                      size: 14,
                      color:
                          selected ? ProfilePalette.pink : theme.textSecondary,
                    ),
                    const Spacer(),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            selected ? ProfilePalette.pink : Colors.transparent,
                        border: Border.all(
                          color: selected
                              ? ProfilePalette.pink
                              : theme.textMuted.withValues(alpha: 0.6),
                          width: 1.3,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check,
                              size: 10,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _ThemePreview(mode: option.mode),
                const SizedBox(height: 8),
                Text(
                  option.title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? ProfilePalette.pink : theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        option.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: theme.textMuted,
                        ),
                      ),
                    ),
                    if (applied)
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: ProfilePalette.green,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemePreview extends StatelessWidget {
  final ThemeMode mode;

  const _ThemePreview({required this.mode});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 46,
        child: mode == ThemeMode.system
            ? Row(
                children: const [
                  Expanded(child: _ThemePreviewPane(isDark: true)),
                  Expanded(child: _ThemePreviewPane(isDark: false)),
                ],
              )
            : _ThemePreviewPane(isDark: mode == ThemeMode.dark),
      ),
    );
  }
}

class _ThemePreviewPane extends StatelessWidget {
  final bool isDark;

  const _ThemePreviewPane({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final background =
        isDark ? const Color(0xFF0B0D17) : const Color(0xFFF8F3EC);
    final card = isDark ? const Color(0xFF171B2C) : Colors.white;
    final line = isDark
        ? Colors.white.withValues(alpha: 0.24)
        : const Color(0xFF6B5E6E).withValues(alpha: 0.26);
    final accent = isDark ? ProfilePalette.pink : ProfilePalette.purple;

    return Container(
      color: background,
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 4,
            decoration: BoxDecoration(
              gradient: ProfilePalette.primaryButton,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 4,
                          decoration: BoxDecoration(
                            color: line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 18,
                          height: 3,
                          decoration: BoxDecoration(
                            color: line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 3,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Container(
                              width: 7,
                              height: 3,
                              decoration: BoxDecoration(
                                color: line,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplyThemeButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ApplyThemeButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            gradient: ProfilePalette.primaryButton,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: ProfilePalette.magenta.withValues(alpha: 0.24),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_outline, size: 16, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'Apply Theme',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
