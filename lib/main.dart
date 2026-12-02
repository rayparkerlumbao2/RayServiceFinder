import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/admin/admin_main_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/common/splash_screen.dart';
import 'screens/provider/provider_main_screen.dart';
import 'screens/resident/resident_main_screen.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'theme/app_motion.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set system navigation and status bar style
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Initialize Firebase using the generated DefaultFirebaseOptions
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization notice: $e');
  }

  runApp(const ServiceFinderApp());
}

class ServiceFinderApp extends StatefulWidget {
  const ServiceFinderApp({super.key});

  @override
  State<ServiceFinderApp> createState() => _ServiceFinderAppState();
}

class _ServiceFinderAppState extends State<ServiceFinderApp> {
  final AppState _appState = AppState();

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      appState: _appState,
      child: AnimatedBuilder(
        animation: _appState,
        builder: (context, _) {
          AppColors.isDark = _appState.isDarkMode;
          return MaterialApp(
            title: 'ServiceFinder',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: _appState.themeMode,
            home: const RootGateScreen(),
          );
        },
      ),
    );
  }
}

/// RootGateScreen determines whether to show Splash Loading Screen, Welcome onboarding,
/// Resident Main Screen, Provider Dashboard, or Admin Console based on current state.
class RootGateScreen extends StatefulWidget {
  const RootGateScreen({super.key});

  @override
  State<RootGateScreen> createState() => _RootGateScreenState();
}

class _RootGateScreenState extends State<RootGateScreen> {
  bool _minSplashElapsed = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() => _minSplashElapsed = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final reduce = AppMotion.reduceMotion(context);

    final String gateKey;
    final Widget screen;
    if (!_minSplashElapsed || appState.isSessionLoading) {
      gateKey = 'splash';
      screen = const SplashLoadingScreen(key: ValueKey('splash'));
    } else if (!appState.isAuthenticated) {
      gateKey = 'welcome';
      screen = const WelcomeScreen(key: ValueKey('welcome'));
    } else if (appState.isAdminLoggedIn) {
      gateKey = 'admin';
      screen = const AdminMainScreen(key: ValueKey('admin'));
    } else if (appState.isProviderLoggedIn) {
      gateKey = 'provider';
      screen = const ProviderMainScreen(key: ValueKey('provider'));
    } else {
      gateKey = 'resident';
      screen = const ResidentMainScreen(key: ValueKey('resident'));
    }

    return AnimatedSwitcher(
      duration: AppMotion.duration(context, AppMotion.tabDuration),
      switchInCurve: AppMotion.enterCurve,
      switchOutCurve: AppMotion.exitCurve,
      transitionBuilder: (child, animation) {
        if (reduce) {
          return FadeTransition(opacity: animation, child: child);
        }
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(gateKey),
        child: screen,
      ),
    );
  }
}
