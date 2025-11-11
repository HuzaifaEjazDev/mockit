import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import '../../models/mockup_categories.dart';
import '../../models/mockup/product_model.dart';
import '../../viewmodels/mockup_provider.dart';
import '../../services/gemini_service.dart';
import 'mockup_result_screen.dart';

class MockupUpdatedFlowScreen extends StatefulWidget {
  final String? preselectedImageUrl;
  final String? preselectedCategoryName;

  const MockupUpdatedFlowScreen({
    super.key,
    this.preselectedImageUrl,
    this.preselectedCategoryName,
  });

  @override
  State<MockupUpdatedFlowScreen> createState() =>
      _MockupUpdatedFlowScreenState();
}

class _MockupUpdatedFlowScreenState extends State<MockupUpdatedFlowScreen>
    with SingleTickerProviderStateMixin {
  String? _selectedCategoryName;
  String? _selectedMockupFile;

  // Image selection state
  File? _selectedImage;
  String? _selectedImageBase64; // Store base64 data for wallpaper images
  final ImagePicker _picker = ImagePicker();
  bool _isGenerating = false;

  // Mockup customization state
  String _selectedColor = '#FFFFFF'; // Default white
  String _selectedPosition = 'center'; // Default position
  String _selectedEnvironment = 'plain'; // Default environment

  // Custom color picker state
  bool _showCustomColorPicker = false;
  HSVColor _customHsvColor = HSVColor.fromColor(Colors.white);

  // Scroll controller for categories
  final ScrollController _categoryScrollController = ScrollController();

  // Auto-selection state management
  bool _hasAutoSelectedCategory = false;
  bool _hasAutoSelectedMockup = false;

  /// Get positions based on product category
  List<Map<String, String>> _getPositionsForCategory(String category) {
    switch (category) {
      case 'men_clothing':
      case 'women_clothing':
      case 'kids_clothing':
        return [
          {'name': 'Center', 'value': 'center'},
          {'name': 'Top Right (Pocket)', 'value': 'top_right_pocket'},
          {'name': 'Left Sleeve', 'value': 'left_sleeve'},
          {'name': 'Right Sleeve', 'value': 'right_sleeve'},
          {'name': 'All Over Print', 'value': 'all_over'},
        ];
      case 'accessories':
        return [
          {'name': 'Center Front', 'value': 'center_front'},
          {'name': 'Top Panel', 'value': 'top_panel'},
          {'name': 'Side Panel', 'value': 'side_panel'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      case 'home':
        return [
          {'name': 'Center Front', 'value': 'center_front'},
          {'name': 'Wrap Around', 'value': 'wrap_around'},
          {'name': 'Handle Area', 'value': 'handle_area'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      case 'sports':
        return [
          {'name': 'Center', 'value': 'center'},
          {'name': 'Grip Area', 'value': 'grip_area'},
          {'name': 'Side Panel', 'value': 'side_panel'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      case 'tech':
        return [
          {'name': 'Center', 'value': 'center'},
          {'name': 'Back Panel', 'value': 'back_panel'},
          {'name': 'Corner', 'value': 'corner'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      case 'footwear':
        return [
          {'name': 'Center Side', 'value': 'center_side'},
          {'name': 'Toe Area', 'value': 'toe_area'},
          {'name': 'Heel Area', 'value': 'heel_area'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      case 'pets':
        return [
          {'name': 'Center Back', 'value': 'center_back'},
          {'name': 'Chest Area', 'value': 'chest_area'},
          {'name': 'Side Panel', 'value': 'side_panel'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      default:
        return [
          {'name': 'Center', 'value': 'center'},
          {'name': 'All Over Print', 'value': 'all_over'},
        ];
    }
  }

  /// Get environments based on product category
  List<Map<String, String>> _getEnvironmentsForCategory(String category) {
    switch (category) {
      case 'men_clothing':
      case 'women_clothing':
      case 'kids_clothing':
        return [
          {'name': 'Plain', 'value': 'plain'},
          {'name': 'Casual Street', 'value': 'casual_street'},
          {'name': 'Urban Setting', 'value': 'urban_setting'},
          {'name': 'Park/Outdoor', 'value': 'park_outdoor'},
        ];
      case 'accessories':
        return [
          {'name': 'Plain', 'value': 'plain'},
          {'name': 'Urban Street', 'value': 'urban_street'},
          {'name': 'Casual Setting', 'value': 'casual_setting'},
        ];
      case 'home':
        return [
          {'name': 'Plain', 'value': 'plain'},
          {'name': 'Kitchen Table', 'value': 'kitchen_table'},
          {'name': 'Cozy Home', 'value': 'cozy_home'},
          {'name': 'Modern Interior', 'value': 'modern_interior'},
        ];
      case 'sports':
        return [
          {'name': 'Plain', 'value': 'plain'},
          {'name': 'Gym/Fitness', 'value': 'gym_fitness'},
          {'name': 'Outdoor Sports', 'value': 'outdoor_sports'},
          {'name': 'Sports Field', 'value': 'sports_field'},
        ];
      case 'tech':
        return [
          {'name': 'Plain', 'value': 'plain'},
          {'name': 'Office Desk', 'value': 'office_desk'},
          {'name': 'Modern Workspace', 'value': 'modern_workspace'},
          {'name': 'Tech Environment', 'value': 'tech_environment'},
        ];
      case 'footwear':
        return [
          {'name': 'Plain', 'value': 'plain'},
          {'name': 'Street Style', 'value': 'street_style'},
          {'name': 'Urban Walkway', 'value': 'urban_walkway'},
          {'name': 'Casual Setting', 'value': 'casual_setting'},
        ];
      case 'pets':
        return [
          {'name': 'Plain', 'value': 'plain'},
          {'name': 'Home Interior', 'value': 'home_interior'},
          {'name': 'Garden/Park', 'value': 'garden_park'},
          {'name': 'Pet Play Area', 'value': 'pet_play_area'},
        ];
      default:
        return [
          {'name': 'Plain', 'value': 'plain'},
          {'name': 'Center', 'value': 'center'},
        ];
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // If a preselected category is provided, set it as the selected category
        if (widget.preselectedCategoryName != null) {
          setState(() {
            _selectedCategoryName = widget.preselectedCategoryName;
            _hasAutoSelectedCategory = true;
          });

          // Auto-select first mockup for the selected category
          _autoSelectFirstMockup();

          // Scroll to the selected category after a short delay
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              _scrollToSelectedCategory();
            }
          });
        } else {
          // Auto-select first category if no category is preselected
          _autoSelectFirstCategory();
        }

        // If a preselected image URL is provided, set it as the selected image
        if (widget.preselectedImageUrl != null) {
          // We'll need to download the image and set it as a file
          _downloadAndSetPreselectedImage(widget.preselectedImageUrl!);
        }
      }
    });
  }

  @override
  void dispose() {
    _categoryScrollController.dispose();
    super.dispose();
  }

  /// Auto-selects first category when no category is preselected
  void _autoSelectFirstCategory() {
    if (!_hasAutoSelectedCategory &&
        _selectedCategoryName == null &&
        widget.preselectedCategoryName == null) {
      final categories = MockupCategories.getAllCategories();
      if (categories.isNotEmpty) {
        final firstCategory = categories.first;
        setState(() {
          _selectedCategoryName = firstCategory;
          _hasAutoSelectedCategory = true;
        });

        // Auto-select first mockup for the first category
        _autoSelectFirstMockup();

        // Scroll to the selected category after a short delay
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            _scrollToSelectedCategory();
          }
        });
      }
    }
  }

  /// Auto-selects first mockup when category is selected
  void _autoSelectFirstMockup() {
    if (!_hasAutoSelectedMockup &&
        _selectedMockupFile == null &&
        _selectedCategoryName != null) {
      final mockupFiles = MockupCategories.getCategoryFiles(
        _selectedCategoryName!,
      );
      if (mockupFiles.isNotEmpty) {
        setState(() {
          _selectedMockupFile = mockupFiles.first;
          _hasAutoSelectedMockup = true;
        });
      }
    }
  }

  /// Picks an image from gallery or camera
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
      );

      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
      }
    }
  }

  /// Generates a mockup for the selected category and mockup file
  Future<void> _generateMockup() async {
    // Check if we have either a selected image or base64 data
    if (_selectedImage == null && _selectedImageBase64 == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an image first')),
        );
      }
      return;
    }

    // Check if a mockup file is selected
    if (_selectedMockupFile == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a mockup first')),
        );
      }
      return;
    }

    setState(() {
      _isGenerating = true;
    });

    try {
      // Use Gemini API for mockup generation
      await _generateMockupWithGemini();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error generating mockup: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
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
      print('Error loading asset to temp file: $e');
      return null;
    }
  }

  /// Generates mockup using Gemini API
  Future<void> _generateMockupWithGemini() async {
    try {
      // Check if Gemini API is configured
      if (!GeminiService.isApiKeyConfigured()) {
        throw Exception(
          'Gemini API key is not configured. Please check the service configuration.',
        );
      }

      // Use the mockup provider to generate with Gemini
      final mockupProvider = Provider.of<MockupProvider>(
        context,
        listen: false,
      );
      final referenceAssetPath = 'assets/mockups/$_selectedMockupFile';

      if (_selectedImageBase64 != null) {
        // Use base64 method for wallpaper images
        print('Using base64 image for mockup generation');

        // Load reference image from assets and convert to base64
        final byteData = await rootBundle.load(referenceAssetPath);
        final referenceBytes = byteData.buffer.asUint8List();
        final referenceBase64 = base64Encode(referenceBytes);

        await mockupProvider.generateMockupWithGeminiFromBase64(
          referenceBase64: referenceBase64,
          designBase64: _selectedImageBase64!,
          referenceMimeType: 'image/png', // Assuming PNG for mockup assets
          designMimeType: 'image/jpeg', // Assuming JPEG for wallpapers
          scale: 100,
          horizontalOffset: 0,
          verticalOffset: 0,
          rotation: 0,
          selectedColor: _selectedColor,
          selectedPosition: _selectedPosition,
          selectedEnvironment: _selectedEnvironment,
        );
      } else {
        // Use file method for uploaded images
        print('Using file image for mockup generation');

        print('Loading reference asset: $referenceAssetPath');

        final referenceImage = await _loadAssetToTempFile(referenceAssetPath);
        if (referenceImage == null) {
          throw Exception(
            'Failed to load reference mockup asset: $referenceAssetPath',
          );
        }

        print('Reference asset loaded to temp file: ${referenceImage.path}');

        await mockupProvider.generateMockupWithGemini(
          referenceImage: referenceImage,
          designImage: _selectedImage!,
          scale: 100,
          horizontalOffset: 0,
          verticalOffset: 0,
          rotation: 0,
          selectedColor: _selectedColor,
          selectedPosition: _selectedPosition,
          selectedEnvironment: _selectedEnvironment,
        );

        // Clean up temporary reference file
        try {
          await referenceImage.delete();
          print('Temporary reference file cleaned up');
        } catch (e) {
          print('Warning: Failed to clean up temporary reference file: $e');
        }
      }

      // Check if generation was successful
      if (mockupProvider.geminiMockupResult != null) {
        if (mounted) {
          // Create dummy product for navigation
          final dummyProduct = Product(
            id: 1,
            title:
                '$_selectedCategoryName (MockUp It - $_selectedColor - ${_getPositionsForCategory(_selectedCategoryName!).firstWhere((p) => p['value'] == _selectedPosition, orElse: () => {'name': 'Center'})['name']} - ${_getEnvironmentsForCategory(_selectedCategoryName!).firstWhere((e) => e['value'] == _selectedEnvironment, orElse: () => {'name': 'Plain'})['name']})',
            image: referenceAssetPath,
          );

          final dummyVariant = Variant(
            id: 1,
            name: 'MockUp It',
            image: referenceAssetPath,
          );

          // Navigate to result screen with Gemini-generated mockup
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MockupResultScreen(
                taskKey: 'mockupit${DateTime.now().millisecondsSinceEpoch}',
                product: dummyProduct,
                variant: dummyVariant,
                geminiImageData: mockupProvider.geminiMockupResult,
              ),
            ),
          );
        }
      } else {
        throw Exception('Gemini mockup generation returned no result');
      }
    } catch (e) {
      throw Exception('Gemini API generation failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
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
              // Header with back button
              Container(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Mockup Generator',
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Categories section
                      _buildCategoriesSection(),

                      const SizedBox(height: 24),

                      // Mockups section
                      if (_selectedCategoryName != null) ...[
                        _buildMockupsSection(),
                        const SizedBox(height: 24),
                      ],

                      // Image upload section
                      if (_selectedMockupFile != null ||
                          widget.preselectedImageUrl != null) ...[
                        _buildImageUploadSection(),
                        const SizedBox(height: 24),
                      ],

                      // Color selection section
                      if (_selectedMockupFile != null) ...[
                        _buildColorSelectionSection(),
                        const SizedBox(height: 16),
                      ],

                      // Position selection section
                      if (_selectedMockupFile != null) ...[
                        _buildPositionSelectionSection(),
                        const SizedBox(height: 16),
                      ],

                      // Environment selection section
                      if (_selectedMockupFile != null) ...[
                        _buildEnvironmentSelectionSection(),
                        const SizedBox(height: 16),
                      ],

                      // Generate button
                      if (_selectedMockupFile != null &&
                          (_selectedImage != null ||
                              _selectedImageBase64 != null))
                        _buildGenerateButton(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the color selection section with custom color picker
  Widget _buildColorSelectionSection() {
    final predefinedColors = [
      {'name': 'White', 'hex': '#FFFFFF'},
      {'name': 'Black', 'hex': '#000000'},
      {'name': 'Red', 'hex': '#FF0000'},
      {'name': 'Blue', 'hex': '#0000FF'},
      {'name': 'Green', 'hex': '#00FF00'},
      {'name': 'Yellow', 'hex': '#FFFF00'},
      {'name': 'Purple', 'hex': '#800080'},
      {'name': 'Orange', 'hex': '#FFA500'},
      {'name': 'Pink', 'hex': '#FFC0CB'},
      {'name': 'Gray', 'hex': '#808080'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.palette, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'Item Color',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Predefined colors
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: predefinedColors.length + 1, // +1 for custom color
              itemBuilder: (context, index) {
                if (index == predefinedColors.length) {
                  // Custom color picker button
                  final isCustomSelected =
                      !_showCustomColorPicker &&
                      !predefinedColors.any((c) => c['hex'] == _selectedColor);

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _showCustomColorPicker = true;
                      });
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.red,
                            Colors.blue,
                            Colors.green,
                            Colors.yellow,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isCustomSelected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.3),
                          width: isCustomSelected ? 3 : 1,
                        ),
                      ),
                      child: isCustomSelected
                          ? const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 20,
                            )
                          : const Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  );
                }

                final color = predefinedColors[index];
                final isSelected =
                    _selectedColor == color['hex'] && !_showCustomColorPicker;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColor = color['hex']!;
                      _showCustomColorPicker = false;
                    });
                  },
                  child: Container(
                    width: 50,
                    height: 50,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Color(
                        int.parse(color['hex']!.replaceFirst('#', '0xFF')),
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.3),
                        width: isSelected ? 3 : 1,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                );
              },
            ),
          ),

          // Custom color picker
          if (_showCustomColorPicker) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'Custom Color',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _showCustomColorPicker = false;
                          });
                        },
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      // Color preview
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _customHsvColor.toColor(),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // HSV sliders
                      Expanded(
                        child: Column(
                          children: [
                            // Hue slider
                            _buildColorSlider('Hue', _customHsvColor.hue, (
                              value,
                            ) {
                              setState(() {
                                _customHsvColor = HSVColor.fromAHSV(
                                  _customHsvColor.alpha,
                                  value,
                                  _customHsvColor.saturation,
                                  _customHsvColor.value,
                                );
                                _selectedColor =
                                    '#${_customHsvColor.toColor().value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
                              });
                            }, Colors.red),
                            const SizedBox(height: 8),
                            // Saturation slider
                            _buildColorSlider(
                              'Saturation',
                              _customHsvColor.saturation,
                              (value) {
                                setState(() {
                                  _customHsvColor = HSVColor.fromAHSV(
                                    _customHsvColor.alpha,
                                    _customHsvColor.hue,
                                    value,
                                    _customHsvColor.value,
                                  );
                                  _selectedColor =
                                      '#${_customHsvColor.toColor().value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
                                });
                              },
                              Colors.grey,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 8),
          Text(
            _showCustomColorPicker
                ? 'Selected: Custom (${_selectedColor})'
                : 'Selected: ${predefinedColors.firstWhere((c) => c['hex'] == _selectedColor, orElse: () => {'name': 'Custom'})['name']}',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a color slider for HSV values
  Widget _buildColorSlider(
    String label,
    double value,
    Function(double) onChanged,
    Color activeColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: activeColor,
            inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
            thumbColor: Colors.white,
            overlayColor: Colors.white.withValues(alpha: 0.2),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            trackHeight: 4,
          ),
          child: Slider(
            value: value,
            min: 0.0,
            max: label == 'Hue' ? 360.0 : 1.0,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  /// Builds the position selection section
  Widget _buildPositionSelectionSection() {
    // Get positions based on selected category
    final positions = _selectedCategoryName != null
        ? _getPositionsForCategory(_selectedCategoryName!)
        : [
            {'name': 'Center', 'value': 'center'},
            {'name': 'All Over Print', 'value': 'all_over'},
          ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.place, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'Design Position',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: positions.length,
              itemBuilder: (context, index) {
                final position = positions[index];
                final isSelected = _selectedPosition == position['value'];

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedPosition = position['value']!;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF6C63FF)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        position['name']!,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Selected: ${positions.firstWhere((p) => p['value'] == _selectedPosition, orElse: () => {'name': 'Center'})['name']}',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the environment selection section
  Widget _buildEnvironmentSelectionSection() {
    // Get environments based on selected category
    final environments = _selectedCategoryName != null
        ? _getEnvironmentsForCategory(_selectedCategoryName!)
        : [
            {'name': 'Plain', 'value': 'plain'},
          ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.landscape, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'Environment',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: environments.length,
              itemBuilder: (context, index) {
                final environment = environments[index];
                final isSelected = _selectedEnvironment == environment['value'];

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedEnvironment = environment['value']!;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF6C63FF)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        environment['name']!,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Selected: ${environments.firstWhere((e) => e['value'] == _selectedEnvironment, orElse: () => {'name': 'Plain'})['name']}',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the generate button with improved design
  Widget _buildGenerateButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
            offset: const Offset(0, 8),
            blurRadius: 16,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isGenerating ? null : _generateMockup,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 20),
          backgroundColor: const Color(0xFF6C63FF),
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: _isGenerating
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Generating Mockup...',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Generate Mockup',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// Builds the categories selection section
  Widget _buildCategoriesSection() {
    final categories = MockupCategories.getAllCategories();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.category_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Select Category',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 140,
          child: ListView.builder(
            controller: _categoryScrollController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = _selectedCategoryName == category;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedCategoryName = category;
                    _selectedMockupFile = null;
                    _hasAutoSelectedMockup = false;
                    if (widget.preselectedImageUrl == null) {
                      _selectedImage = null;
                    }
                  });

                  // Auto-select first mockup for the selected category
                  _autoSelectFirstMockup();
                },
                child: Container(
                  width: 120,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: isSelected
                        ? Border.all(color: const Color(0xFF6C63FF), width: 2.5)
                        : Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1,
                          ),
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(
                          color: const Color(0xFF6C63FF).withValues(alpha: 0.4),
                          offset: const Offset(0, 4),
                          blurRadius: 12,
                          spreadRadius: 1,
                        )
                      else
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          offset: const Offset(0, 4),
                          blurRadius: 8,
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        // Background Image - use first mockup from category
                        Positioned.fill(
                          child: Image.asset(
                            'assets/mockups/${MockupCategories.getCategoryFiles(category).first}',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      const Color(
                                        0xFF6C63FF,
                                      ).withValues(alpha: 0.8),
                                      const Color(
                                        0xFF5A52E0,
                                      ).withValues(alpha: 0.8),
                                    ],
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    _getCategoryIcon(category),
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        // Gradient Overlay at bottom
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 60,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.8),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Category Name
                        Positioned(
                          bottom: 8,
                          left: 0,
                          right: 0,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              _formatCategoryName(category),
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),

                        // Selected indicator
                        if (isSelected)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6C63FF),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF6C63FF,
                                    ).withValues(alpha: 0.6),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Builds the mockups selection section
  Widget _buildMockupsSection() {
    if (_selectedCategoryName == null) {
      return const SizedBox.shrink();
    }

    final mockupFiles = MockupCategories.getCategoryFiles(
      _selectedCategoryName!,
    );

    if (mockupFiles.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.image_not_supported_outlined,
                size: 48,
                color: Colors.white.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 12),
              Text(
                'No mockups found in this category',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.design_services_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Select Mockup',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            itemCount: mockupFiles.length,
            itemBuilder: (context, index) {
              final mockupFile = mockupFiles[index];
              final isSelected = _selectedMockupFile == mockupFile;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedMockupFile = mockupFile;
                    if (widget.preselectedImageUrl == null) {
                      _selectedImage = null;
                    }
                  });
                },
                child: Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: isSelected
                        ? Border.all(color: const Color(0xFF6C63FF), width: 2.5)
                        : Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1,
                          ),
                    boxShadow: [
                      if (isSelected)
                        BoxShadow(
                          color: const Color(0xFF6C63FF).withValues(alpha: 0.4),
                          offset: const Offset(0, 4),
                          blurRadius: 12,
                          spreadRadius: 1,
                        )
                      else
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          offset: const Offset(0, 4),
                          blurRadius: 8,
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        // Background Image
                        Positioned.fill(
                          child: Image.asset(
                            'assets/mockups/$mockupFile',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[900],
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.image_not_supported,
                                    color: Colors.white,
                                    size: 48,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        // Selected indicator
                        if (isSelected)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6C63FF),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF6C63FF,
                                    ).withValues(alpha: 0.6),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Builds the image upload section
  Widget _buildImageUploadSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'Upload Your Design',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),

          // Image Preview - show when image is selected (either preselected, base64, or user uploaded)
          if (_selectedImage != null)
            Container(
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.grey[900],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    // Image
                    Positioned.fill(
                      child: Image.file(_selectedImage!, fit: BoxFit.contain),
                    ),
                    // Top overlay with share and clear buttons
                    Positioned(
                      top: 8,
                      left: 8,
                      right: 8,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Share button
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.share,
                                color: Colors.white,
                                size: 20,
                              ),
                              onPressed: () => _shareSelectedImage(),
                            ),
                          ),
                          // Clear icon
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.clear,
                                color: Colors.white,
                                size: 24,
                              ),
                              onPressed: () {
                                setState(() {
                                  _selectedImage = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_selectedImageBase64 != null)
            Container(
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.grey[900],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    // Base64 Image
                    Positioned.fill(
                      child: Image.memory(
                        base64Decode(_selectedImageBase64!),
                        fit: BoxFit.contain,
                      ),
                    ),
                    // Top overlay with share and clear buttons
                    Positioned(
                      top: 8,
                      left: 8,
                      right: 8,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Share button
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.share,
                                color: Colors.white,
                                size: 20,
                              ),
                              onPressed: () => _shareSelectedImage(),
                            ),
                          ),
                          // Clear icon
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.clear,
                                color: Colors.white,
                                size: 24,
                              ),
                              onPressed: () {
                                setState(() {
                                  _selectedImageBase64 = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (widget.preselectedImageUrl != null)
            Container(
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.grey[900],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    // Network Image (loading)
                    Positioned.fill(
                      child: Image.network(
                        widget.preselectedImageUrl!,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                  : null,
                              color: const Color(0xFF6C63FF),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 48,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Failed to load wallpaper',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            // Show nothing when no image is selected
            const SizedBox.shrink(),

          const SizedBox(height: 24),

          // Single Upload Button with white border (only show if no base64 image)
          if (_selectedImageBase64 == null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _showImageSourceBottomSheet,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: const Text('Upload your Image'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Colors.white),
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Shows bottom sheet with image source options
  void _showImageSourceBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black,
      builder: (BuildContext context) {
        return Container(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[600],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Select Image Source',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),

                // Gallery Option
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: Colors.white,
                    size: 30,
                  ),
                  title: const Text(
                    'Gallery',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),

                const SizedBox(height: 16),

                // Camera Option
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt,
                    color: Colors.white,
                    size: 30,
                  ),
                  title: const Text(
                    'Camera',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Downloads and sets a preselected image from URL
  Future<void> _downloadAndSetPreselectedImage(String imageUrl) async {
    try {
      print('Downloading preselected image from: $imageUrl');

      // Download the image
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        // Convert to base64
        final base64String = base64Encode(response.bodyBytes);

        if (mounted) {
          setState(() {
            _selectedImageBase64 = base64String;
          });
          print('Image downloaded and converted to base64 successfully');
        }
      } else {
        throw Exception('Failed to download image: ${response.statusCode}');
      }
    } catch (e) {
      print('Error downloading preselected image: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading wallpaper: $e')));
      }
    }
  }

  /// Formats category name for display
  String _formatCategoryName(String name) {
    if (name.isEmpty) return name;

    // Replace underscores with spaces and capitalize each word
    String formatted = name.replaceAll('_', ' ');
    List<String> words = formatted.split(' ');
    formatted = words
        .map((word) {
          if (word.isEmpty) return word;
          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');

    return formatted;
  }

  /// Gets icon for category
  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'men_clothing':
        return Icons.man;
      case 'women_clothing':
        return Icons.woman;
      case 'kids_clothing':
        return Icons.child_care;
      case 'accessories':
        return Icons.watch;
      case 'home':
        return Icons.home;
      case 'sports':
        return Icons.sports;
      case 'tech':
        return Icons.devices;
      case 'footwear':
        return Icons.sports_football;
      case 'pets':
        return Icons.pets;
      default:
        return Icons.category;
    }
  }

  /// Scrolls to the selected category in the horizontal list
  void _scrollToSelectedCategory() {
    if (_selectedCategoryName == null ||
        !_categoryScrollController.hasClients) {
      return;
    }

    final categories = MockupCategories.getAllCategories();
    final selectedIndex = categories.indexWhere(
      (category) => category == _selectedCategoryName,
    );

    if (selectedIndex != -1) {
      // Calculate the scroll position to center the selected category
      final itemWidth = 140.0;
      final itemMargin = 16.0;
      final scrollPosition =
          (selectedIndex * (itemWidth + itemMargin)) -
          (MediaQuery.of(context).size.width / 2) +
          (itemWidth / 2);

      // Animate to the calculated position
      _categoryScrollController.animateTo(
        scrollPosition.clamp(
          0.0,
          _categoryScrollController.position.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  /// Shares the selected image (file or base64)
  Future<void> _shareSelectedImage() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preparing image for sharing...')),
      );

      File? tempFile;

      if (_selectedImage != null) {
        // Use the selected file directly
        tempFile = _selectedImage!;
      } else if (_selectedImageBase64 != null) {
        // Create temporary file from base64
        final tempDir = await getTemporaryDirectory();
        final fileName =
            'mockit_design_${DateTime.now().millisecondsSinceEpoch}.png';
        final filePath = '${tempDir.path}/$fileName';
        tempFile = File(filePath);

        final bytes = base64Decode(_selectedImageBase64!);
        await tempFile.writeAsBytes(bytes);
      }

      if (tempFile != null) {
        final XFile xFile = XFile(tempFile.path);
        await Share.shareXFiles(
          [xFile],
          text:
              'Check out this design I created with MockIt! 🎨\n\nCategory: ${_formatCategoryName(_selectedCategoryName ?? 'Unknown')}\nColor: ${_selectedColor}\nPosition: ${_getPositionsForCategory(_selectedCategoryName ?? '').firstWhere((p) => p['value'] == _selectedPosition, orElse: () => {'name': 'Center'})['name']}',
        );

        // Clean up temporary file if we created one
        if (_selectedImageBase64 != null &&
            tempFile.path.contains('mockit_design_')) {
          await Future.delayed(const Duration(seconds: 5));
          if (await tempFile.exists()) {
            await tempFile.delete();
          }
        }
      }
    } catch (e) {
      // Fallback: try to share as text if file sharing fails
      try {
        await Share.share(
          'I\'m creating an awesome mockup with MockIt! 🎨\n\nCategory: ${_formatCategoryName(_selectedCategoryName ?? 'Unknown')}\nColor: ${_selectedColor}\nPosition: ${_getPositionsForCategory(_selectedCategoryName ?? '').firstWhere((p) => p['value'] == _selectedPosition, orElse: () => {'name': 'Center'})['name']}',
        );
      } catch (shareError) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sharing failed: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}
