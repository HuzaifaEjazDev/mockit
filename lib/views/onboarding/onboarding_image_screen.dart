import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OnboardingImageScreen extends StatefulWidget {
  final String selectedCategory;
  final Function(String, String, String)
  onImageSelected; // image, color, position

  const OnboardingImageScreen({
    super.key,
    required this.selectedCategory,
    required this.onImageSelected,
  });

  @override
  State<OnboardingImageScreen> createState() => _OnboardingImageScreenState();
}

class _OnboardingImageScreenState extends State<OnboardingImageScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  File? _selectedImage;
  String? _selectedImageUrl; // For sample designs
  bool _isUploading = false;

  // Customization options
  String _selectedColor = '#FFFFFF'; // Default white
  String _selectedPosition = 'center'; // Default position

  // Sample designs for testing - only 3
  final List<String> _sampleDesigns = [
    'https://images.unsplash.com/photo-1541961017774-22349e4a1262?w=400&h=400&fit=crop',
    'https://images.unsplash.com/photo-1579546929518-9e396f3cc809?w=400&h=400&fit=crop',
    'https://images.unsplash.com/photo-1578662996442-48f60103fc96?w=400&h=400&fit=crop',
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _selectedImageUrl = null; // Clear sample selection
        _isUploading = true;
      });

      // Simulate processing
      await Future.delayed(const Duration(milliseconds: 500));

      setState(() {
        _isUploading = false;
      });

      // Notify parent that an image has been selected
      widget.onImageSelected(
        _selectedImage!.path,
        _selectedColor,
        _selectedPosition,
      );
    }
  }

  void _selectSampleDesign(String imageUrl) {
    setState(() {
      _selectedImage = null; // Clear file selection
      _selectedImageUrl = imageUrl; // Set the selected sample design
      _isUploading = true;
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _isUploading = false;
      });
      // Also notify parent that an image has been selected
      widget.onImageSelected(
        imageUrl,
        _selectedColor,
        _selectedPosition,
      );
    });
  }

  /// Get positions based on product category
  List<Map<String, String>> _getPositionsForCategory(String category) {
    switch (category) {
      case 'men_clothing':
      case 'women_clothing':
      case 'kids_clothing':
        return [
          {'name': 'Center', 'value': 'center'},
          {'name': 'Pocket', 'value': 'top_right_pocket'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      case 'accessories':
        return [
          {'name': 'Center', 'value': 'center_front'},
          {'name': 'Side', 'value': 'side_panel'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      case 'home':
        return [
          {'name': 'Center', 'value': 'center_front'},
          {'name': 'Wrap', 'value': 'wrap_around'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      case 'tech':
        return [
          {'name': 'Center', 'value': 'center'},
          {'name': 'Back', 'value': 'back_panel'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
      default:
        return [
          {'name': 'Center', 'value': 'center'},
          {'name': 'All Over', 'value': 'all_over'},
        ];
    }
  }

  void _continueWithSelection() {
    String imageToPass;
    if (_selectedImage != null) {
      imageToPass = _selectedImage!.path;
    } else if (_selectedImageUrl != null) {
      imageToPass = _selectedImageUrl!;
    } else {
      // Use first sample design if no image selected
      imageToPass = _sampleDesigns[0];
    }
    
    // Pass the values to the parent widget
    widget.onImageSelected(
      imageToPass,
      _selectedColor,
      _selectedPosition,
    );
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
          child: SingleChildScrollView(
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
                                'Add Your Design',
                                style: GoogleFonts.poppins(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Upload your own or try a sample',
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

                  // Upload Section
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: _buildUploadSection(),
                  ),

                  const SizedBox(height: 20),

                  // Sample Designs
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sample designs',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildSampleGrid(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Color Selection
                  if (_selectedImage != null || _selectedImageUrl != null)
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildColorSelectionSection(),
                    ),

                  if (_selectedImage != null || _selectedImageUrl != null)
                    const SizedBox(height: 16),

                  // Position Selection
                  if (_selectedImage != null || _selectedImageUrl != null)
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildPositionSelectionSection(),
                    ),

                  const SizedBox(height: 20),

                  // Continue Button
                  if (_selectedImage != null || _selectedImageUrl != null)
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: ElevatedButton(
                        onPressed: _continueWithSelection,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[400],
                          foregroundColor: Colors.black,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Continue',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Loading Overlay
                  if (_isUploading)
                    Container(
                      // color: Colors.black.withValues(alpha: 0.7),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.green,
                              ),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Processing...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUploadSection() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 120,
        width: MediaQuery.of(context).size.width,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: _selectedImage != null
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      _selectedImage!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.black.withValues(alpha: 0.3),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_circle,
                        size: 40,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_upload,
                    size: 32,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap to upload',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'JPG, PNG up to 10MB',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSampleGrid() {
    return SizedBox(
      height: 120,
      child: Row(
        children: _sampleDesigns.map((imageUrl) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _SampleDesignCard(
                imageUrl: imageUrl,
                onTap: () => _selectSampleDesign(imageUrl),
                isSelected: _selectedImageUrl == imageUrl,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Builds the color selection section
  Widget _buildColorSelectionSection() {
    final predefinedColors = [
      {'name': 'White', 'hex': '#E0E0E0'}, // Subtle White
      {'name': 'Black', 'hex': '#303030'}, // Subtle Black
      {'name': 'Red', 'hex': '#BF3030'}, // Subtle Red
      {'name': 'Blue', 'hex': '#3030BF'}, // Subtle Blue
      {'name': 'Green', 'hex': '#30BF30'}, // Subtle Green
      {'name': 'Yellow', 'hex': '#BFBF30'}, // Subtle Yellow
      {'name': 'Purple', 'hex': '#BF30BF'}, // Subtle Purple
      {'name': 'Orange', 'hex': '#BF6030'}, // Subtle Orange
      {'name': 'Cyan', 'hex': '#30BFBF'}, // Subtle Cyan
      {'name': 'Magenta', 'hex': '#BF30BF'}, // Subtle Magenta
      {'name': 'Gray', 'hex': '#808080'}, // Subtle Gray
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
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: predefinedColors.length,
              itemBuilder: (context, index) {
                final color = predefinedColors[index];
                final isSelected = _selectedColor == color['hex'];

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColor = color['hex']!;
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
        ],
      ),
    );
  }

  /// Builds the position selection section
  Widget _buildPositionSelectionSection() {
    final positions = _getPositionsForCategory(widget.selectedCategory);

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
        ],
      ),
    );
  }
}

class _SampleDesignCard extends StatefulWidget {
  final String imageUrl;
  final VoidCallback onTap;
  final bool isSelected;

  const _SampleDesignCard({
    required this.imageUrl,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  State<_SampleDesignCard> createState() => _SampleDesignCardState();
}

class _SampleDesignCardState extends State<_SampleDesignCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: widget.isSelected
                    ? Border.all(color: Colors.green, width: 3)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    offset: const Offset(0, 2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: widget.imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: Colors.white.withValues(alpha: 0.1),
                    child: const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.white.withValues(alpha: 0.1),
                    child: const Center(
                      child: Icon(
                        Icons.image_not_supported,
                        color: Colors.white54,
                        size: 20,
                      ),
                    ),
                  ),
                ),

                // Selected indicator
              ),
            ),
          );
        },
      ),
    );
  }
}
