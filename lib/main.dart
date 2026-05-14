import 'dart:ui'; // PlatformDispatcher for Crashlytics
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import 'config/app_theme.dart';
import 'providers/app_provider.dart';
import 'screens/home_screen.dart';
import 'screens/processing_screen.dart';
import 'screens/ordering_screen.dart';
import 'screens/review_screen.dart';
import 'screens/waiter_screen.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // For User type
import 'package:firebase_crashlytics/firebase_crashlytics.dart'; // 🚨 Crashlytics
import 'services/config_service.dart';
import 'services/auth_service.dart';
import 'services/storage_service.dart';
import 'screens/welcome_screen.dart';
import 'screens/tutorial_screen.dart';
import 'screens/paywall_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Prime image-path cache so history thumbnails can resolve filenames
  // synchronously inside widget builds without each frame re-awaiting
  // getApplicationDocumentsDirectory.
  await StorageService().primeImagePathCache();

  // Load .env
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    print("Error loading .env: $e");
  }

  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Initialize Remote Config
    await ConfigService().initialize();

    // 🚨 Initialize Crashlytics
    // 讓 Flutter 的 UI 错誤自動回報到 Crashlytics
    FlutterError.onError = (errorDetails) {
      print('🚨 [Crashlytics] Flutter Error: ${errorDetails.exceptionAsString()}');
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    };
    // 讓 Dart 的非同步錯誤（Zone 內）也回報到 Crashlytics
    PlatformDispatcher.instance.onError = (error, stack) {
      print('🚨 [Crashlytics] Async Error: $error');
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    print('✅ [Crashlytics] 操作已啟動，準備捕捉崩潰');
  } catch (e) {
    print("Firebase Init Error: $e");
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

// ... (existing imports)

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return MaterialApp(
          title: 'CamMenu',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: provider.themeMode,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en'), // English
            Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'), // Traditional Chinese
            Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'), // Simplified Chinese
            Locale('ja'), // Japanese
          ],
          home: const AuthWrapper(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    // Restore guest session if exists
    AuthService().checkGuestStatus();
  }

  @override
  Widget build(BuildContext context) {
    // Listen to Guest Mode changes
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService().isGuestNotifier,
      builder: (context, isGuest, child) {
         if (isGuest) {
            print("AuthWrapper: Guest Mode Active, showing OnboardingGuard");
            return const OnboardingGuard();
         }

         // We use a StreamBuilder to listen to Auth State at the top level
         return StreamBuilder<User?>(
          stream: AuthService().authStateChanges,
          builder: (context, snapshot) {
            // Wireless loading state if connection is waiting (optional but good)
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            final user = snapshot.data;
            print("AuthWrapper: User state changed: ${user?.uid}"); // DEBUG LOG
            
            // Note: Also check if we just initialized and need to check local storage for guest mode persistence
            // Ideally AuthService checkGuestStatus() should be called early in main() or in Init state of AuthWrapper.
            // Let's assume AuthService.checkGuestStatus() is called in main or constructor.

            if (user == null) {
              print("AuthWrapper: User is null, showing WelcomeScreen"); // DEBUG LOG
              return const WelcomeScreen();
            }

            // User is logged in, check Onboarding status
            print("AuthWrapper: User logged in, showing OnboardingGuard"); // DEBUG LOG
            return const OnboardingGuard();
          },
        );
      },
    );
  }
}

class OnboardingGuard extends StatefulWidget {
  const OnboardingGuard({super.key});

  @override
  State<OnboardingGuard> createState() => _OnboardingGuardState();
}

class _OnboardingGuardState extends State<OnboardingGuard> {
  final StorageService _storage = StorageService();
  bool? _hasSeenOnboarding;

  @override
  void initState() {
    super.initState();
    print("OnboardingGuard: initState"); // DEBUG LOG
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    print("OnboardingGuard: Checking storage..."); // DEBUG LOG
    final seen = await _storage.getHasSeenOnboarding();
    print("OnboardingGuard: hasSeenOnboarding = $seen"); // DEBUG LOG
    
    if (mounted) {
      setState(() => _hasSeenOnboarding = seen);
    }
  }

  Future<void> _finishOnboarding() async {
    print("OnboardingGuard: Finishing onboarding"); // DEBUG LOG
    // 1. Show Paywall Logic
    await Navigator.of(context).push(
       MaterialPageRoute(builder: (_) => const PaywallScreen(isFromOnboarding: true)),
    );
    
    // 2. Mark as seen regardless of purchase
    await _storage.setHasSeenOnboarding(true);
    
    // 3. Update State to show Home
    if (mounted) {
      setState(() => _hasSeenOnboarding = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasSeenOnboarding == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_hasSeenOnboarding!) {
      print("OnboardingGuard: Showing TutorialScreen"); // DEBUG LOG
      return TutorialScreen(onDone: _finishOnboarding);
    }

    print("OnboardingGuard: Showing AppNavigator (Home)"); // DEBUG LOG
    return const AppNavigator();
  }
}

class AppNavigator extends StatelessWidget {
  const AppNavigator({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppProvider>().currentScreen;

    // Simple view switching based on provider state
    // mimicking the React state-based navigation
    switch (state) {
      case AppState.home:
        return const HomeScreen();
      case AppState.processing:
        return const ProcessingScreen();
      case AppState.ordering:
        return const OrderingScreen();
      case AppState.review:
        return const ReviewScreen();
      case AppState.waiterView:
        return const WaiterScreen();
    }
  }
}
