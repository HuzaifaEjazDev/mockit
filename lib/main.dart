import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallpapers/viewmodels/mockup_provider.dart';
import 'package:wallpapers/viewmodels/product_provider.dart';
import 'dart:async'; // For unawaited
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
        title: 'Wallpapers',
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

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeScreen();
  }
}
