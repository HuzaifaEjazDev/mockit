import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../home_screen.dart';
import 'onboarding_welcome_screen.dart';
import 'onboarding_image_screen.dart';
import 'onboarding_mockup_screen.dart';
import 'onboarding_rating_screen.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  // Onboarding data
  String? _selectedCategory;
  String? _selectedImage;
  String _selectedColor = '#FFFFFF';
  String _selectedPosition = 'center';

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_completed', true);

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint('Error completing onboarding: $e');
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false,
        );
      }
    }
  }

  void _goToStep(int step) {
    if (step >= 0 && step < 4) {
      setState(() {
        _currentStep = step;
        // Reset image selection when navigating to the image selection screen
        if (step == 1) {
          _selectedImage = null;
        }
      });
      _pageController.animateToPage(
        step,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _onProductSelected(String category) {
    setState(() {
      _selectedCategory = category;
    });
    _goToStep(1);
  }

  void _onImageSelected(String image, String color, String position) {
    setState(() {
      _selectedImage = image;
      _selectedColor = color;
      _selectedPosition = position;
    });
    // Don't automatically go to next step - let user click Next button
  }

  void _onRatingComplete() {
    _completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Progress Indicator
              _buildProgressIndicator(),

              // Page View
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    OnboardingWelcomeScreen(
                      onProductSelected: _onProductSelected,
                    ),
                    OnboardingImageScreen(
                      selectedCategory: _selectedCategory ?? '',
                      onImageSelected: _onImageSelected,
                    ),
                    OnboardingMockupScreen(
                      selectedCategory: _selectedCategory ?? '',
                      selectedImage: _selectedImage ?? '',
                      selectedColor: _selectedColor,
                      selectedPosition: _selectedPosition,
                    ),
                    OnboardingRatingScreen(onRatingComplete: _onRatingComplete),
                  ],
                ),
              ),

              // Navigation Controls (optional - for testing)
              if (_currentStep > 0 && _currentStep < 3)
                _buildNavigationControls(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          // Back button (except on first screen)
          if (_currentStep > 0)
            IconButton(
              onPressed: () => _goToStep(_currentStep - 1),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                padding: const EdgeInsets.all(8),
              ),
            ),

          // Progress dots
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                final isActive = index == _currentStep;
                final isCompleted = index < _currentStep;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: isActive ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? Colors.green[400]
                          : isActive
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ),

          // Skip button (except on last screen)
          if (_currentStep < 3)
            TextButton(
              onPressed: _completeOnboarding,
              child: Text(
                'Skip',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ),

          // Spacer for symmetry when back is hidden but skip is shown
          if (_currentStep == 0) const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildNavigationControls() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: () => _goToStep(_currentStep - 1),
            child: Text(
              'Back',
              style: GoogleFonts.poppins(
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
          Text(
            'Step ${_currentStep + 1} of 4',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 12,
            ),
          ),
          ElevatedButton(
            onPressed: _currentStep == 1
                ? (_selectedImage != null ? () => _goToStep(_currentStep + 1) : null)
                : _currentStep == 2
                    ? null
                    : () => _goToStep(_currentStep + 1),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[400],
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text(
              'Next',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// Static method to check if onboarding should be shown
class OnboardingManager {
  static Future<bool> shouldShowOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return !(prefs.getBool('onboarding_completed') ?? false);
    } catch (e) {
      debugPrint('Error checking onboarding status: $e');
      return true; // Show onboarding if there's an error
    }
  }

  static Future<void> resetOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('onboarding_completed');
      await prefs.remove('has_rated');
      await prefs.remove('user_rating');
    } catch (e) {
      debugPrint('Error resetting onboarding: $e');
    }
  }
}
