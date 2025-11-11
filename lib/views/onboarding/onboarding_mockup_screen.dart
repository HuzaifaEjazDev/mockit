import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import 'package:flutter/material.dart';
import 'package:compare_image_slider/compare_image_slider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import '../../services/gemini_service.dart';
import '../../models/mockup/product_model.dart';
import '../../models/mockup_categories.dart';
import 'onboarding_rating_screen.dart';
import '../home_screen.dart';

class OnboardingMockupScreen extends StatefulWidget {
  final String selectedCategory;
  final String selectedImage;
  final String selectedColor;
  final String selectedPosition;

  const OnboardingMockupScreen({
    super.key,
    required this.selectedCategory,
    required this.selectedImage,
    this.selectedColor = '#FFFFFF',
    this.selectedPosition = 'center',
  });

  @override
  State<OnboardingMockupScreen> createState() => _OnboardingMockupScreenState();
}

class _OnboardingMockupScreenState extends State<OnboardingMockupScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _progressController;
  late Animation<double> _fadeAnimation;

  bool _isGenerating = true;
  String? _generatedImageData;
  File? _imageFile;
  String? _errorMessage;
  Product? _selectedProduct;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _progressController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _fadeController.forward();
    _generateMockup();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _generateMockup() async {
    try {
      // Select a product from the category - get the actual mockup file
      final categoryFiles = MockupCategories.getCategoryFiles(
        widget.selectedCategory,
      );
      if (categoryFiles.isEmpty) {
        throw Exception(
          'No mockup files found for category: ${widget.selectedCategory}',
        );
      }

      String selectedMockupFile;

      // Select specific mockup based on category
      switch (widget.selectedCategory) {
        case 'accessories':
          selectedMockupFile = 'tote_1.png'; // Use tote bag for accessories
          break;
        case 'home':
          selectedMockupFile = 'home_white_mug.jpg'; // Use mug for home
          break;
        case 'tech':
          selectedMockupFile = 'phone_16pro.jpg'; // Use phone case for tech
          break;
        case 'men_clothing':
          selectedMockupFile = 'men_white_shirt_pose2.jpg'; // Use men's t-shirt
          break;
        case 'women_clothing':
          selectedMockupFile = 'girl_white_dress.jpg'; // Use women's dress
          break;
        case 'kids_clothing':
          selectedMockupFile = 'kid_shirt_front.jpg'; // Use kid's shirt
          break;
        default:
          selectedMockupFile = categoryFiles.first; // Fallback to first file
      }
      _selectedProduct = Product(
        id: 1,
        title: _getCategoryDisplayName(widget.selectedCategory),
        image: 'assets/mockups/$selectedMockupFile',
      );

      debugPrint(
        'Selected mockup file: $selectedMockupFile for category: ${widget.selectedCategory}',
      );

      // Start progress animation
      _progressController.forward();

      // Generate mockup using Gemini
      final result = await _generateMockupWithGemini();

      if (result != null) {
        setState(() {
          _generatedImageData = result;
          _isGenerating = false;
        });
        await _createImageFile();
      } else {
        throw Exception('Failed to generate mockup');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
        _isGenerating = false;
      });
    }
  }

  Future<void> _createImageFile() async {
    if (_generatedImageData == null) return;

    try {
      final bytes = base64Decode(_generatedImageData!);
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
        '${tempDir.path}/mockup_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await tempFile.writeAsBytes(bytes);
      setState(() {
        _imageFile = tempFile;
      });
    } catch (e) {
      debugPrint('Error creating image file: $e');
    }
  }

  Future<String?> _generateMockupWithGemini() async {
    try {
      // Get reference image (product mockup) - this is the mockup template
      final referenceImagePath =
          _selectedProduct?.image ?? 'assets/mockups/tshirt_mockup.png';
      debugPrint('Using reference image: $referenceImagePath');

      // Handle design image - could be file path or URL
      File designFile;
      if (widget.selectedImage.startsWith('http')) {
        // Download image from URL
        debugPrint(
          'Downloading design image from URL: ${widget.selectedImage}',
        );
        final response = await http.get(Uri.parse(widget.selectedImage));
        final tempDir = await getTemporaryDirectory();
        designFile = File(
          '${tempDir.path}/design_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        await designFile.writeAsBytes(response.bodyBytes);
        debugPrint('Downloaded design image to: ${designFile.path}');
      } else {
        // Use local file
        designFile = File(widget.selectedImage);
        debugPrint('Using local design file: ${designFile.path}');
      }

      // Load reference image from assets and save to temp file
      final referenceFile = await _loadAssetToTempFile(referenceImagePath);
      if (referenceFile == null) {
        throw Exception('Failed to load reference image from assets');
      }
      debugPrint('Loaded reference asset to temp file: ${referenceFile.path}');

      // Generate mockup using Gemini with customization options
      final result = await GeminiService.generateMockup(
        referenceImage: referenceFile,
        designImage: designFile,
        selectedColor: widget.selectedColor,
        selectedPosition: widget.selectedPosition,
      );

      // Clean up temp reference file
      try {
        await referenceFile.delete();
      } catch (e) {
        debugPrint('Failed to clean up temp reference file: $e');
      }

      return result;
    } catch (e) {
      debugPrint('Error generating mockup: $e');
      return null;
    }
  }

  /// Load asset from bundle and save to temporary file
  Future<File?> _loadAssetToTempFile(String assetPath) async {
    try {
      final byteData = await rootBundle.load(assetPath);
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/${assetPath.split('/').last}');
      await tempFile.writeAsBytes(byteData.buffer.asUint8List());
      return tempFile;
    } catch (e) {
      debugPrint('Error loading asset to temp file: $e');
      return null;
    }
  }

  String _getCategoryDisplayName(String category) {
    switch (category) {
      case 'men_clothing':
        return 'Men\'s T-Shirt';
      case 'women_clothing':
        return 'Women\'s T-Shirt';
      case 'kids_clothing':
        return 'Kids T-Shirt';
      case 'accessories':
        return 'Tote Bag';
      case 'home':
        return 'Mug';
      case 'tech':
        return 'Phone Case';
      default:
        return 'Product';
    }
  }

  void _onContinue() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => OnboardingRatingScreen(
          onRatingComplete: () {
            // Navigate to home screen after rating
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const HomeScreen()),
              (route) => false,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Header
                Row(
                  children: [
                    Expanded(
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isGenerating
                                  ? 'Creating Your Mockup'
                                  : 'Mockup is ready',
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              _isGenerating
                                  ? 'Please wait while we generate your design'
                                  : 'Move the slider to see the before/after comparison',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Content
                Expanded(
                  child: _isGenerating
                      ? _buildGeneratingView()
                      : _buildResultView(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGeneratingView() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(40),
          margin: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated Product Image with Magic Stars - Same as MockupResultScreen
              Stack(
                alignment: Alignment.center,
                children: [
                  // Animated Product Image
                  TweenAnimationBuilder(
                    duration: const Duration(seconds: 2),
                    tween: Tween<double>(begin: 0, end: 1),
                    builder: (context, double value, child) {
                      return Transform.scale(
                        scale: 0.8 + (0.2 * value),
                        child: Opacity(
                          opacity: value,
                          child: Image.asset(
                            'assets/images/background_image.png',
                            width: 250,
                            height: 250,
                            fit: BoxFit.contain,
                          ),
                        ),
                      );
                    },
                  ),
                  // Magic Stars Lottie Animation on top
                  Positioned.fill(
                    child: Lottie.asset(
                      'assets/lotties/loading.json',
                      width: 150,
                      height: 150,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
              // const SizedBox(height: 32),
              // Text(
              //   'Generating your mockup...',
              //   style: GoogleFonts.poppins(
              //     fontSize: 22,
              //     fontWeight: FontWeight.bold,
              //     color: Colors.white,
              //   ),
              // ),
              // const SizedBox(height: 12),
              // Text(
              //   'This may take a few moments',
              //   style: GoogleFonts.poppins(
              //     fontSize: 16,
              //     color: Colors.grey[300],
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultView() {
    if (_errorMessage != null) {
      return _buildErrorView();
    }

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        children: [
          // Before/After Comparison
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _imageFile != null && _selectedProduct != null
                    ? CompareImageSlider(
                        // Before image should be the product mockup template
                        beforeImage: AssetImage(
                          _selectedProduct!.image ??
                              'assets/mockups/tshirt_mockup.png',
                        ),
                        // After image is the generated mockup
                        afterImage: FileImage(_imageFile!),
                        sliderColor: Colors.green,
                        sliderThickness: 6,
                      )
                    : Container(
                        color: Colors.white.withValues(alpha: 0.1),
                        child: const Center(
                          child: Text(
                            'Preview unavailable',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                      ),
              ),
            ),
          ),

          // Continue Button
          Container(
            margin: const EdgeInsets.all(20),
            child: ElevatedButton(
              onPressed: _onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[400],
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text('Continue', style: GoogleFonts.poppins(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.withValues(alpha: 0.5)),
            ),
            child: Icon(Icons.error_outline, size: 48, color: Colors.red[400]),
          ),
          const SizedBox(height: 16),
          Text(
            'Oops! Something went wrong',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage ?? 'Please try again',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isGenerating = true;
                _errorMessage = null;
              });
              _generateMockup();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[400],
              foregroundColor: Colors.black,
            ),
            child: Text(
              'Try Again',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
