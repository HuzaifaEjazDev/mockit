import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mockup/printfile_model.dart';
import '../../models/mockup/product_model.dart';
import '../../services/imgbb_service.dart';
import '../../viewmodels/product_provider.dart';
import '../../viewmodels/mockup_provider.dart';
import 'mockup_result_screen.dart';

class MockupUpdatedFlowScreen extends StatefulWidget {
  final String? preselectedImageUrl;
  final int? preselectedCategoryId; // Add this parameter
  final String? preselectedCategoryName; // Add this parameter

  const MockupUpdatedFlowScreen({
    super.key,
    this.preselectedImageUrl,
    this.preselectedCategoryId,
    this.preselectedCategoryName,
  });

  @override
  State<MockupUpdatedFlowScreen> createState() =>
      _MockupUpdatedFlowScreenState();
}

class _MockupUpdatedFlowScreenState extends State<MockupUpdatedFlowScreen>
    with SingleTickerProviderStateMixin {
  int? _selectedCategoryId;
  String? _selectedCategoryName;
  Product? _selectedProduct;

  // Variant selection state
  List<Variant> _variants = [];
  String? _selectedColor;
  Variant? _selectedVariant;

  // Printfile related state
  PrintfileResult? _printfileResult;
  bool _isLoadingPrintfiles = false;
  String? _printfileError;
  String? _selectedPlacement;

  // Image selection state
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool _isGenerating = false;
  bool _isUploading = false;

  // Scroll controller for categories
  final ScrollController _categoryScrollController = ScrollController();

  // Auto-selection state management
  bool _hasAutoSelectedCategory = false;
  bool _hasAutoSelectedProduct = false;
  bool _hasAutoSelectedColor = false;
  bool _hasAutoSelectedVariant = false;
  bool _hasAutoSelectedPlacement = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final productProvider = Provider.of<ProductProvider>(
          context,
          listen: false,
        );
        productProvider.fetchCategories();

        // If a preselected image URL is provided, set it as the selected image
        if (widget.preselectedImageUrl != null) {
          // We'll need to download the image and set it as a file
          _downloadAndSetPreselectedImage(widget.preselectedImageUrl!);
        }

        // If a preselected category is provided, set it as the selected category
        if (widget.preselectedCategoryId != null &&
            widget.preselectedCategoryName != null) {
          setState(() {
            _selectedCategoryId = widget.preselectedCategoryId;
            _selectedCategoryName = widget.preselectedCategoryName;
          });

          // Fetch products for the selected category
          productProvider.fetchProductsByCategory(
            widget.preselectedCategoryId!,
          );

          // Scroll to the selected category after a short delay to ensure the list is built
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              _scrollToSelectedCategory();
            }
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _categoryScrollController.dispose();
    super.dispose();
  }

  /// Auto-selects first category when categories are loaded and no category is preselected
  void _autoSelectFirstCategory(ProductProvider provider) {
    if (!_hasAutoSelectedCategory &&
        _selectedCategoryId == null &&
        widget.preselectedCategoryId == null &&
        provider.categories.isNotEmpty) {
      final firstCategory = provider.categories.first;
      setState(() {
        _selectedCategoryId = firstCategory.id;
        _selectedCategoryName = firstCategory.title;
        _hasAutoSelectedCategory = true;
      });

      // Fetch products for the first category
      provider.fetchProductsByCategory(firstCategory.id);

      // Scroll to the selected category after a short delay
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          _scrollToSelectedCategory();
        }
      });
    }
  }

  /// Auto-selects first product when products are loaded
  void _autoSelectFirstProduct(ProductProvider provider) {
    if (!_hasAutoSelectedProduct &&
        _selectedProduct == null &&
        provider.products.isNotEmpty) {
      final firstProduct = provider.products.first;
      setState(() {
        _selectedProduct = firstProduct;
        _hasAutoSelectedProduct = true;
      });

      // Load variants for the first product
      _loadVariants(firstProduct);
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

  /// Generates a mockup for the selected product and variant
  Future<void> _generateMockup() async {
    if (_selectedImage == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an image first')),
        );
      }
      return;
    }

    // Check if a placement is selected (required for mockup generation)
    if (_selectedPlacement == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a placement first')),
        );
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isGenerating = true;
        _isUploading = true; // Set uploading state
      });
    }

    String imageUrl = '';
    try {
      // Upload image to ImgBB
      try {
        imageUrl = await ImgBBService.uploadImage(_selectedImage!);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to upload image: $e')));
        }
        return;
      } finally {
        if (mounted) {
          setState(() {
            _isUploading = false;
          });
        }
      }

      // Create mockup task using V1 API with the ImgBB URL
      final mockupProvider = Provider.of<MockupProvider>(
        context,
        listen: false,
      );

      await mockupProvider.createMockupTaskV1(
        productId: _selectedProduct!.id,
        variantId: _selectedVariant!.id,
        format: 'jpg',
        width: 1800,
        imageUrl: imageUrl, // Use the ImgBB URL instead of static URL
        placementStyle: 'fit', // Use fit positioning by default
        placement: _selectedPlacement!, // Use the selected placement
        printfileWidth: 1800,
        printfileHeight: 2400,
      );

      if (mockupProvider.taskKey != null && mounted) {
        // Navigate to result screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MockupResultScreen(
              taskKey: mockupProvider.taskKey!,
              product: _selectedProduct!,
              variant: _selectedVariant!,
            ),
          ),
        );
      }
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

  /// Loads product variants from API or cache
  Future<void> _loadVariants(Product product) async {
    try {
      // First check if variants are already in the product
      if (product.variants != null && product.variants!.isNotEmpty) {
        setState(() {
          _variants = product.variants!;
        });
      } else {
        // Fetch variants from API
        final productProvider = Provider.of<ProductProvider>(
          context,
          listen: false,
        );
        final variants = await productProvider.getCatalogProductVariants(
          product.id,
        );
        setState(() {
          _variants = variants;
        });
      }

      // Auto-select first color if colors exist, otherwise auto-select first variant
      if (_variants.isNotEmpty) {
        final uniqueColors = _getUniqueColors();
        if (uniqueColors.isNotEmpty && !_hasAutoSelectedColor) {
          setState(() {
            _selectedColor = uniqueColors.first;
            _hasAutoSelectedColor = true;
          });
          // Auto-select first variant for the selected color
          final colorVariants = _getVariantsForSelectedColor();
          if (colorVariants.isNotEmpty && !_hasAutoSelectedVariant) {
            setState(() {
              _selectedVariant = colorVariants.first;
              _hasAutoSelectedVariant = true;
            });
          }
        } else if (!_hasAutoSelectedVariant) {
          // No colors available, auto-select first variant
          setState(() {
            _selectedVariant = _variants.first;
            _hasAutoSelectedVariant = true;
          });
        }

        // Load printfiles for the selected variant
        _loadPrintfiles(product);
      }
    } catch (e) {
      setState(() {
        // Handle error
      });
    }
  }

  /// Gets list of unique colors from variants
  List<String> _getUniqueColors() {
    final colors = _variants
        .where((variant) => variant.color != null && variant.color!.isNotEmpty)
        .map((variant) => variant.color!)
        .toSet()
        .toList();
    return colors;
  }

  /// Checks if colors are available for variants
  bool _hasColorsAvailable() {
    return _getUniqueColors().isNotEmpty;
  }

  /// Gets variants for the selected color
  List<Variant> _getVariantsForSelectedColor() {
    if (_selectedColor == null) return [];
    return _variants
        .where((variant) => variant.color == _selectedColor)
        .toList();
  }

  /// Loads printfiles for the selected variant
  Future<void> _loadPrintfiles(Product product) async {
    if (_selectedVariant == null) return;

    setState(() {
      _isLoadingPrintfiles = true;
      _printfileError = null;
    });

    try {
      final provider = Provider.of<ProductProvider>(context, listen: false);
      final result = await provider.getProductVariantPrintfiles(product.id);

      setState(() {
        _printfileResult = result;
        // Auto-select the first placement option if no placement is selected
        if (_printfileResult != null &&
            _selectedPlacement == null &&
            !_hasAutoSelectedPlacement) {
          final variantPrintfile = _printfileResult!.variant_printfiles
              .where((vp) => vp.variant_id == _selectedVariant!.id)
              .firstOrNull;

          if (variantPrintfile != null &&
              variantPrintfile.placements.isNotEmpty) {
            setState(() {
              _selectedPlacement = variantPrintfile.placements.keys.first;
              _hasAutoSelectedPlacement = true;
            });
          }
        }
      });
    } catch (e) {
      setState(() {
        _printfileError = e.toString();
      });
    } finally {
      setState(() {
        _isLoadingPrintfiles = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    print('Building MockupUpdatedFlowScreen');
    print('Preselected image URL: ${widget.preselectedImageUrl}');
    print('Selected image path: ${_selectedImage?.path}');
    print('Preselected category ID: ${widget.preselectedCategoryId}');
    print('Selected category ID: $_selectedCategoryId');

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Consumer<ProductProvider>(
            builder: (context, provider, child) {
              // Auto-select first category when categories are loaded
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _autoSelectFirstCategory(provider);
              });

              // Auto-select first product when products are loaded for selected category
              if (_selectedCategoryId != null && provider.products.isNotEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _autoSelectFirstProduct(provider);
                });
              }

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with back button
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Mockup Generator',
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Categories section
                    _buildCategoriesSection(provider),

                    // Products section
                    _buildProductsSection(provider),

                    // Product details section (variants, colors, placements)
                    if (_selectedProduct != null) ...[
                      const SizedBox(height: 16),
                      _buildProductDetailsSection(),
                    ],

                    // Image upload section
                    if ((_selectedProduct != null &&
                            _selectedVariant != null &&
                            _selectedPlacement != null) ||
                        widget.preselectedImageUrl != null)
                      _buildImageUploadSection(),

                    // Generate button
                    if (_selectedProduct != null &&
                        _selectedVariant != null &&
                        _selectedPlacement != null)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                offset: const Offset(0, 5),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _isGenerating || _isUploading
                                ? null
                                : _generateMockup,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              backgroundColor: const Color(0xFF6C63FF),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey.withOpacity(
                                0.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: _isGenerating
                                ? _isUploading
                                      ? Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              'Uploading Image...',
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              'Generating Mockup...',
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        )
                                : Text(
                                    'Generate Mockup',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Builds the categories selection section
  Widget _buildCategoriesSection(ProductProvider provider) {
    if (provider.isLoading && provider.categories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.0),
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (provider.error != null && provider.categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Column(
            children: [
              Text(
                'Error: ${provider.error}',
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      offset: const Offset(0, 5),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () {
                    provider.clearError();
                    provider.fetchCategories();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    'Retry',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final categories = provider.categories;

    return SizedBox(
      height: 140,
      child: ListView.builder(
        controller: _categoryScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _selectedCategoryId == category.id;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategoryId = category.id;
                _selectedCategoryName = category.title;
                _selectedProduct = null;
                _selectedVariant = null;
                _selectedPlacement = null;
                // Reset auto-selection flags when user manually selects
                _hasAutoSelectedProduct = false;
                _hasAutoSelectedColor = false;
                _hasAutoSelectedVariant = false;
                _hasAutoSelectedPlacement = false;
                if (widget.preselectedImageUrl == null) {
                  _selectedImage = null;
                }
              });

              final productProvider = Provider.of<ProductProvider>(
                context,
                listen: false,
              );
              productProvider.fetchProductsByCategory(category.id);
            },
            child: Container(
              width: 140,
              margin: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: isSelected
                    ? Border.all(color: const Color(0xFF6C63FF), width: 3)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    offset: const Offset(0, 4),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    // Background Image
                    Positioned.fill(
                      child: CachedNetworkImage(
                        imageUrl: category.image_url!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: Colors.grey[800],
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF6C63FF),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              image: AssetImage(
                                'assets/images/container_bg.png',
                              ),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.category,
                              color: Colors.white,
                              size: 64,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Gradient Overlay at bottom
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 70,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.7),
                              Colors.black.withOpacity(0.9),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Category Name
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          category.title,
                          style: GoogleFonts.poppins(
                            fontSize: 15,

                            color: Colors.white,
                            height: 1,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),

                    // Selected indicator
                    if (isSelected)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6C63FF),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF6C63FF).withOpacity(0.5),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 20,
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
    );
  }

  /// Builds the products section
  Widget _buildProductsSection(ProductProvider provider) {
    if (_selectedCategoryId == null) {
      return Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Text(
            'Please select a category to view products',
            style: GoogleFonts.poppins(
              fontSize: 16,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ),
      );
    }

    if (provider.isLoading && provider.products.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20.0),
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (provider.error != null && provider.products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.white.withOpacity(0.6),
              ),
              const SizedBox(height: 16),
              Text(
                'Error loading products',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                provider.error!.contains('type')
                    ? 'Data format error - please try again'
                    : provider.error!,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.6),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      offset: const Offset(0, 5),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: () {
                    provider.clearError();
                    provider.fetchProductsByCategory(_selectedCategoryId!);
                  },
                  icon: const Icon(Icons.refresh),
                  label: Text(
                    'Retry',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final products = provider.products;

    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 64,
                color: Colors.white.withOpacity(0.6),
              ),
              const SizedBox(height: 16),
              Text(
                'No products found',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  color: Colors.white.withOpacity(0.8),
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
        Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text(
            'Products in $_selectedCategoryName',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: products.length,
            itemBuilder: (context, index) {
              return Container(
                margin: const EdgeInsets.only(right: 16),
                child: _buildProductCard(products[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Builds a product card
  Widget _buildProductCard(Product product) {
    final isSelected = _selectedProduct?.id == product.id;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedProduct = product;
          _selectedVariant = null;
          _selectedPlacement = null;
          // Reset auto-selection flags when user manually selects
          _hasAutoSelectedColor = false;
          _hasAutoSelectedVariant = false;
          _hasAutoSelectedPlacement = false;
          if (widget.preselectedImageUrl == null) {
            _selectedImage = null;
          }
        });

        _loadVariants(product);
      },
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? Border.all(color: const Color(0xFF6C63FF), width: 3)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              offset: const Offset(0, 5),
              blurRadius: 10,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Background Image
              Positioned.fill(
                child: product.image != null
                    ? CachedNetworkImage(
                        imageUrl: product.image!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              image: AssetImage(
                                'assets/images/container_bg.png',
                              ),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF6C63FF),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          decoration: BoxDecoration(
                            image: DecorationImage(
                              image: AssetImage(
                                'assets/images/container_bg.png',
                              ),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.image_not_supported,
                              color: Colors.white,
                              size: 64,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          image: DecorationImage(
                            image: AssetImage('assets/images/container_bg.png'),
                            fit: BoxFit.cover,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.image,
                            color: Colors.white,
                            size: 64,
                          ),
                        ),
                      ),
              ),

              // Selected indicator
              if (isSelected)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6C63FF),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6C63FF).withOpacity(0.5),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the product details section (variants, colors, placements)
  Widget _buildProductDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Color selection section
        if (_hasColorsAvailable()) _buildColorSelectionSection(),

        // Printfile placement selection section
        _buildPrintfileSelectionSection(),

        // Display selected product preview
        if (_selectedProduct != null && _selectedVariant != null)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Text(
                //   'Selected Product Preview',
                //   style: GoogleFonts.poppins(
                //     fontSize: 18,
                //     fontWeight: FontWeight.bold,
                //     color: Colors.white,
                //   ),
                // ),
                // const SizedBox(height: 12),
                Container(
                  width: MediaQuery.of(context).size.width,
                  // height: 170,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _selectedVariant?.image != null
                        ? CachedNetworkImage(
                            imageUrl: _selectedVariant!.image!,
                            width: MediaQuery.of(context).size.width * 0.8,
                            // height: 170,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey[200],
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF6C63FF),
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey[200],
                              child: const Icon(
                                Icons.image_not_supported,
                                size: 48,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        : Container(
                            color: Colors.grey[200],
                            child: const Center(
                              child: Icon(
                                Icons.image,
                                size: 48,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Builds the color selection section
  Widget _buildColorSelectionSection() {
    final uniqueColors = _getUniqueColors();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/container_bg.png'),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            offset: const Offset(0, 4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.palette_outlined, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'Choose Color',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: uniqueColors.length,
              itemBuilder: (context, index) {
                final color = uniqueColors[index];
                final colorVariants = _variants
                    .where((v) => v.color == color)
                    .toList();
                final firstVariant = colorVariants.isNotEmpty
                    ? colorVariants.first
                    : null;
                final isSelected = _selectedColor == color;
                final color_code = colorVariants.first.color_code;

                print(color_code);

                return Container(
                  margin: const EdgeInsets.only(right: 12),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedColor = color;
                        _selectedVariant = firstVariant;
                        _selectedPlacement = null;
                        // Reset auto-selection flags when user manually selects
                        _hasAutoSelectedVariant = false;
                        _hasAutoSelectedPlacement = false;
                        if (widget.preselectedImageUrl == null) {
                          _selectedImage = null;
                        }
                      });
                      _loadPrintfiles(_selectedProduct!);
                    },
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF6C63FF)
                              : Colors.grey,
                        ),
                        color: Color(
                          int.parse(color_code!.substring(1, 7), radix: 16) +
                              0xFF000000,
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

  /// Builds the printfile selection section
  Widget _buildPrintfileSelectionSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/container_bg.png'),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            offset: const Offset(0, 4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.style_outlined, color: Colors.white, size: 24),
              const SizedBox(width: 8),
              Text(
                'Select Image Placement',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_isLoadingPrintfiles)
            Container(
              height: 60,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            )
          else if (_printfileError != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.red.shade200),
                color: Colors.white.withOpacity(0.1),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Colors.red.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Failed to load placement options',
                      style: GoogleFonts.poppins(color: Colors.red.shade700),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _loadPrintfiles(_selectedProduct!),
                    child: Text(
                      'Retry',
                      style: GoogleFonts.poppins(color: Colors.red.shade700),
                    ),
                  ),
                ],
              ),
            )
          else if (_printfileResult != null) ...[
            _buildPlacementsList(),
          ],
        ],
      ),
    );
  }

  /// Builds the list of available placement options
  Widget _buildPlacementsList() {
    if (_printfileResult == null) {
      return const SizedBox.shrink();
    }

    final variantPrintfile = _printfileResult!.variant_printfiles
        .where((vp) => vp.variant_id == _selectedVariant?.id)
        .firstOrNull;

    if (variantPrintfile == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white.withOpacity(0.1),
        ),
        child: Text(
          'No placement options available for this variant',
          style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.7)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: variantPrintfile.placements.length,
            itemBuilder: (context, index) {
              final entry = variantPrintfile.placements.entries.elementAt(
                index,
              );
              final placementName = entry.key;
              final isSelected = _selectedPlacement == placementName;

              return Container(
                margin: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedPlacement = null;
                      } else {
                        _selectedPlacement = placementName;
                        // Reset auto-selection flag when user manually selects
                        _hasAutoSelectedPlacement = false;
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 0,
                    ),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                              colors: [
                                const Color(0xFF6C63FF),
                                const Color(0xFF5A52E0),
                              ],
                            )
                          : null,
                      color: isSelected ? null : Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(25),
                      border: isSelected
                          ? Border.all(color: Colors.white, width: 2)
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        _formatPlacementName(placementName),
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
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
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 16),

          // Image Preview - show when image is selected (either preselected or user uploaded)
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
                    // Clear icon overlay
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedImage = null;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.clear,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            // Show nothing when no image is selected (don't show loading indicator after initial load)
            const SizedBox.shrink(),

          const SizedBox(height: 24),

          // Single Upload Button with white border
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
      // Download the image using Dio
      final dio = Dio();
      final tempDir = await getTemporaryDirectory();
      final tempPath =
          '${tempDir.path}/preselected_image_${DateTime.now().millisecondsSinceEpoch}.jpg';

      await dio.download(imageUrl, tempPath);

      // Set the downloaded image as the selected image
      setState(() {
        _selectedImage = File(tempPath);
      });

      // Debug print to check if image is set
      print('Preselected image set: ${_selectedImage?.path}');

      // Show a snackbar to confirm the image was loaded
      // if (mounted) {
      //   ScaffoldMessenger.of(context).showSnackBar(
      //     const SnackBar(content: Text('Image loaded successfully')),
      //   );
      // }
    } catch (e) {
      print('Failed to load preselected image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load preselected image: $e')),
        );
      }
    }
  }

  /// Formats placement name for display: capitalize first letter and replace underscores with spaces
  String _formatPlacementName(String name) {
    if (name.isEmpty) return name;

    // Replace underscores with spaces
    String formatted = name.replaceAll('_', ' ');

    // Capitalize first letter
    if (formatted.length > 1) {
      formatted = '${formatted[0].toUpperCase()}${formatted.substring(1)}';
    } else {
      formatted = formatted.toUpperCase();
    }

    return formatted;
  }

  /// Scrolls to the selected category in the horizontal list
  void _scrollToSelectedCategory() {
    if (_selectedCategoryId == null || !_categoryScrollController.hasClients) {
      return;
    }

    // Get the provider to access the categories list
    final productProvider = Provider.of<ProductProvider>(
      context,
      listen: false,
    );
    final categories = productProvider.categories;

    // Find the index of the selected category
    final selectedIndex = categories.indexWhere(
      (category) => category.id == _selectedCategoryId,
    );

    if (selectedIndex != -1) {
      // Calculate the scroll position to center the selected category
      // Each category item is 100px wide with 4px left margin
      final itemWidth = 100.0;
      final itemMargin = 4.0;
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
}
