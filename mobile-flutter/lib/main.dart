import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/chat/chat_tab_screen.dart';
import 'screens/profile/profile_tab_screen.dart';
import 'screens/home/discovery_tab_screen.dart';
import 'screens/connect/connect_tab_screen.dart';
import 'screens/auth/splash_landing_screen.dart';
import 'screens/auth/basic_profile_page.dart';
import 'services/theme_service.dart';
import 'services/theme_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _supabase = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // If dotenv is causing issues on web, use hardcoded config or guard it:
    await Supabase.initialize(
      url: 'https://ocacwpazrfaecmckmtbz.supabase.co',
      anonKey: 'sb_publishable_azCSUuJEQWq3wkAav24-Gg__BJz36YF',
    );
  } catch (e) {
    debugPrint('Initialization error: $e');
  }

  runApp(const ProviderScope(child: YoUnMeApp()));
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class YoUnMeApp extends StatefulWidget {
  const YoUnMeApp({super.key});

  @override
  State<YoUnMeApp> createState() => _YoUnMeAppState();
}

class _YoUnMeAppState extends State<YoUnMeApp> {
  final ThemeProvider _themeProvider = ThemeProvider();

  @override
  void dispose() {
    _themeProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoUnMeThemeScope(
      notifier: _themeProvider,
      child: AnimatedBuilder(
        animation: _themeProvider,
        builder: (context, _) {
          return MaterialApp(
            title: 'YoUnMe Dating App',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const AppScrollBehavior(),
            themeMode: _themeProvider.themeMode,
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,
              scaffoldBackgroundColor: AppColors.lightBackground,
              cardColor: AppColors.lightCard,
              dividerColor: AppColors.lightBorder,
              colorScheme: const ColorScheme.light(
                primary: AppColors.flamePink,
                secondary: AppColors.cyanAccent,
                surface: AppColors.lightSurface,
                tertiary: AppColors.goldAccent,
                onSurface: AppColors.lightTextPrimary,
                outline: AppColors.lightBorder,
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: AppColors.lightSurface,
                foregroundColor: AppColors.lightTextPrimary,
                elevation: 0,
              ),
              bottomSheetTheme: const BottomSheetThemeData(
                backgroundColor: AppColors.lightSurface,
                surfaceTintColor: Colors.transparent,
              ),
              dividerTheme: const DividerThemeData(
                color: AppColors.lightBorder,
                thickness: 1,
              ),
              listTileTheme: const ListTileThemeData(
                tileColor: Colors.transparent,
              ),
              extensions: const [YoUnMeThemeExtension.light],
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              scaffoldBackgroundColor: AppColors.darkBackground,
              cardColor: AppColors.darkCard,
              dividerColor: AppColors.darkBorder,
              colorScheme: const ColorScheme.dark(
                primary: AppColors.flamePink,
                secondary: AppColors.cyanAccent,
                surface: AppColors.darkSurface,
                tertiary: AppColors.goldAccent,
                onSurface: AppColors.darkTextPrimary,
                outline: AppColors.darkBorder,
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: AppColors.darkSurface,
                foregroundColor: AppColors.darkTextPrimary,
                elevation: 0,
              ),
              bottomSheetTheme: const BottomSheetThemeData(
                backgroundColor: AppColors.darkSurface,
                surfaceTintColor: Colors.transparent,
              ),
              dividerTheme: const DividerThemeData(
                color: AppColors.darkBorder,
                thickness: 1,
              ),
              listTileTheme: const ListTileThemeData(
                tileColor: Colors.transparent,
              ),
              extensions: const [YoUnMeThemeExtension.dark],
            ),
            routes: {
              '/home': (_) => const MainShellScreen(),
              '/profile-setup': (_) => const BasicProfilePage(),
            },
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

// Tab labels & icons
const _kTabLabels = [
  'Home',
  'Connect',
  'Chat',
  'Profile',
];

// Main App Shell
class MainShellScreen extends StatefulWidget {
  final bool showStreakOnEntry;

  const MainShellScreen({super.key, this.showStreakOnEntry = false});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  Widget _buildBody(YoUnMeThemeExtension theme) {
    switch (_currentIndex) {
      case 0:
        return DiscoveryTabScreen(showStreakOnEntry: widget.showStreakOnEntry);
      case 1:
        return const ConnectTabScreen();
      case 2:
        return const ChatTabScreen();
      case 3:
        return const ProfileTabScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.appTheme;

    return Scaffold(
      backgroundColor: const Color(0xFF0D070C),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _buildBody(theme),
        ),
      ),
      bottomNavigationBar: _buildFloatingNavBar(theme),
    );
  }

  Widget _buildFloatingNavBar(YoUnMeThemeExtension theme) {
    final icons = <IconData, IconData>{
      Icons.local_fire_department_outlined: Icons.local_fire_department,
      Icons.favorite_border: Icons.favorite,
      Icons.chat_bubble_outline: Icons.chat_bubble,
      Icons.person_outline: Icons.person,
    };
    final iconEntries = icons.entries.toList();

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1119),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFF2E1E2B),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33EC4899),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: List.generate(4, (i) {
            final active = _currentIndex == i;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _currentIndex = i),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      active ? iconEntries[i].value : iconEntries[i].key,
                      size: 22,
                      color: active
                          ? const Color(0xFFEC4899)
                          : const Color(0xFF9CA3AF),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _kTabLabels[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                        color: active
                            ? const Color(0xFFEC4899)
                            : const Color(0xFF9CA3AF),
                      ),
                    ),
                    const SizedBox(height: 5),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 3,
                      width: active ? 30 : 0,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE11D48), Color(0xFFEC4899)],
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = _supabase.auth.currentSession;

    if (session == null) {
      // User is not logged in - show auth flow
      return SplashLandingScreen(
        onCreateAccount: () {
          // Trigger onboarding flow
        },
        onSignIn: () {
          // Show sign in screen
        },
        onComplete: (data) {
          // Handle onboarding completion
        },
      );
    }

    // User is authenticated - go to main shell
    // Fetch profile data to verify onboarding is complete
    final user = session.user;
    _supabase
        .from('user_profiles')
        .select()
        .eq('user_id', user.id)
        .single()
        .then((resp) {
      // Profile exists, user is good to go
    }).catchError((e) {
      // Profile may not exist yet
    });

    return const MainShellScreen();
  }
}
