import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallpapers/viewmodels/mockup_provider.dart';
import 'package:wallpapers/viewmodels/product_provider.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'views/onboarding/onboarding_flow.dart';
import 'views/home_screen.dart';
import 'services/pexels_service.dart';
import 'services/home_screen_service.dart';

void main() {
  // Preload category data when the app starts
  WidgetsFlutterBinding.ensureInitialized();
  _preloadData();

  runApp(const MyApp());
}

// Preload data in the background
Future<void> _preloadData() async {
  // Don't wait for this to complete, let it run in the background
  unawaited(PexelsService.preloadCategories());
  unawaited(HomeScreenService.preloadHomeScreenData());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => MockupProvider()),
      ],
      child: MaterialApp(
        title: 'MockIt',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.green,
            brightness: Brightness.dark,
          ),
        ),
        home: const MainScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  bool _isLoading = true;
  bool _shouldShowOnboarding = true;

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Future<void> _checkOnboardingStatus() async {
    final shouldShow = await OnboardingFlowManager.shouldShowOnboarding();
    if (mounted) {
      setState(() {
        _shouldShowOnboarding = shouldShow;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/bg.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
            ),
          ),
        ),
      );
    }

    return _shouldShowOnboarding ? const OnboardingFlow() : const HomeScreen();

    // return _shouldShowOnboarding ? const OnboardingFlow() : const HomeScreen();
  }
}

class OnboardingFlowManager {
  static Future<bool> shouldShowOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return !(prefs.getBool('onboarding_completed') ?? false);
    } catch (e) {
      debugPrint('Error checking onboarding status: $e');
      return true;
    }
  }
}
