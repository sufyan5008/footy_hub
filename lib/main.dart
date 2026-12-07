import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'; // REQUIRED FOR ADS
import 'package:football_updates/view/viewmodels/match_viewmodel.dart';
import 'package:football_updates/view/viewmodels/psl_view_model.dart';
import 'package:football_updates/view/viewmodels/theme_viewmodel.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/ad_service.dart';
import 'view/viewmodels/navigation_viewmodel.dart';
import 'view/screens/home.dart';


class AppLifecycleReactor {
  void listenToAppStateChanges() {
    AppStateEventNotifier.startListening();
    AppStateEventNotifier.appStateStream.forEach((state) {
      if (state == AppState.foreground) {
        AdService.showAppOpenAd();
      }
    });
  }
}


void main() async {
  // 1. Mandatory for all async setup
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Load Preferences first (Fast and Critical for UI)
  final prefs = await SharedPreferences.getInstance();
  final bool isDarkMode = prefs.getBool('isDarkMode') ?? false;

  // 3. Initialize Ads in the background (DO NOT AWAIT)
  // We want the app to reach runApp() as fast as possible.
  /*MobileAds.instance.initialize().then((InitializationStatus status) {
    debugPrint("AdMob Initialized: ${status.adapterStatuses}");

    // Set configuration (Optional: Remove test ID for final Store build)
    MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(testDeviceIds: ["5aa4b0b0-f788-4584-889e-6ed05d8a91db"])
    );

    // Pre-load ads ONLY after initialization is confirmed
    AdService.loadAppOpenAd();
    AdService.loadInterstitial();
  });*/

  // 4. Start Lifecycle listening
  AppLifecycleReactor().listenToAppStateChanges();
  // Handle GDPR and then initialize Ads
  AdService.handleConsentAndInitialize(() {
    debugPrint("AdMob and Consent setup complete.");
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeViewModel(isDarkMode)),
        ChangeNotifierProvider(create: (_) => NavigationViewModel()),
        // Cascade operator is fine here
        ChangeNotifierProvider(create: (_) => MatchViewModel()..initialize()),
        ChangeNotifierProvider(create: (_) => PSLViewModel()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeVM = Provider.of<ThemeViewModel>(context);

    const primaryNavy = Color(0xFF1A1F36);
    const secondaryRed = Color(0xFFD32F2F);

    return MaterialApp(
      title: 'Footy Hub',
      debugShowCheckedModeBanner: false,
      themeMode: themeVM.themeMode,

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryNavy,
          primary: primaryNavy,
          secondary: secondaryRed,
          surface: Colors.white,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryNavy,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            color: Colors.white,
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade100, width: 1),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            fontWeight: FontWeight.bold,
            color: primaryNavy,
          ),
          labelLarge: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryNavy,
          primary: primaryNavy,
          secondary: secondaryRed,
          surface: const Color(0xFF1E1E1E),
          background: const Color(0xFF121212),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D0D0D),
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            color: Colors.white,
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1E1E1E),
          surfaceTintColor: const Color(0xFF1E1E1E),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          bodyMedium: TextStyle(color: Colors.white70),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    FlutterNativeSplash.remove();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1F36),
      body: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/lottie/football.json',
              width: 400,
              height: 300,
              repeat: false,
              // Inside _SplashScreenState's Lottie.asset onLoaded:
              onLoaded: (composition) {
                Future.delayed(composition.duration, () {
                  AdService.showAppOpenAd(); // Trigger App Open
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeScreen()));
                });
              },
            ),

            const SizedBox(height: 20),
            const Text(
              "FOOTY HUB",
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
                shadows: [
                  Shadow(
                    blurRadius: 10.0,
                    color: Colors.black26,
                    offset: Offset(2.0, 2.0),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            Text(
              "LIVE UPDATES • 2026",
              style: TextStyle(
                color: Colors.white.withOpacity(0.6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}