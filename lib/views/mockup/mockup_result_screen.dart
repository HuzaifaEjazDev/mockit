import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:compare_image_slider/compare_image_slider.dart';

import 'dart:async';

import '../../models/mockup/product_model.dart';
import '../../models/creation_model.dart';
import '../../viewmodels/mockup_provider.dart';
import '../../services/database_service.dart';
import 'before_after_screen.dart';

class MockupResultScreen extends StatefulWidget {
  final String taskKey;
  final Product product;
  final Variant variant;
  final String? geminiImageData;

  const MockupResultScreen({
    super.key,
    required this.taskKey,
    required this.product,
    required this.variant,
    this.geminiImageData,
  });

  @override
  State<MockupResultScreen> createState() => _MockupResultScreenState();
}

class _MockupResultScreenState extends State<MockupResultScreen> {
  Timer? _pollTimer;
  bool _isPolling = false;
  bool _isSaving = false;
  bool _isSaved = false;

  // Before/After slider state
  bool _showBeforeAfter = false;
  double _sliderValue = 0.5;

  @override
  void initState() {
    super.initState();

    // If we have Gemini image data, no need to poll
    if (widget.geminiImageData != null) {
      setState(() {
        _isPolling = false;
      });
    } else {
      setState(() {
        _isPolling = true;
      });
      _startPolling();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  /// Starts polling for mockup task status
  void _startPolling() {
    final mockupProvider = Provider.of<MockupProvider>(context, listen: false);

    // Poll every 3 seconds
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (!_isPolling) {
        timer.cancel();
        return;
      }

      await mockupProvider.getMockupTaskResult(widget.taskKey);

      if (mockupProvider.mockupResult != null) {
        final status = mockupProvider.mockupResult!['status'];
        if (status == 'completed' || status == 'failed') {
          if (mounted) {
            setState(() {
              _isPolling = false;
            });
          }
          timer.cancel();
        }
      }
    });

    // Initial fetch - delay until after first build to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        mockupProvider.getMockupTaskResult(widget.taskKey);
      }
    });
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
          child: Column(
            children: [
              // Custom Header
              _buildCustomHeader(),

              // Main Content - Enhanced Image Display
              Expanded(child: _buildEnhancedImageDisplay()),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the enhanced image display with interactive features
  Widget _buildEnhancedImageDisplay() {
    // Show loading state if polling for task result
    if (_isPolling) {
      return _buildLoadingState();
    }

    if (widget.geminiImageData == null) {
      return _buildEmptyState();
    }

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Main Content
            if (_showBeforeAfter)
              _buildBeforeAfterComparison()
            else
              _buildSingleImageDisplay(),

            // Top Controls
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Before/After Toggle Button
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: IconButton(
                      icon: Icon(
                        _showBeforeAfter ? Icons.compare : Icons.compare_arrows,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          _showBeforeAfter = !_showBeforeAfter;
                          _sliderValue = 0.5;
                        });
                      },
                    ),
                  ),
                  // Dedicated Before/After Screen Button
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF6C63FF).withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.slideshow, color: Colors.white),
                      onPressed: _navigateToBeforeAfterScreen,
                    ),
                  ),
                  // Full Screen Button
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.fullscreen, color: Colors.white),
                      onPressed: () => _showFullScreenViewer(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds single image display (normal view)
  Widget _buildSingleImageDisplay() {
    return GestureDetector(
      onTap: () => _showFullScreenViewer(),
      child: Image.memory(
        base64Decode(widget.geminiImageData!),
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
      ),
    );
  }

  /// Builds before/after comparison view using compare_image_slider package
  Widget _buildBeforeAfterComparison() {
    return CompareImageSlider(
      beforeImage: AssetImage(
        widget.product.image ?? 'assets/mockups/tshirt_mockup.png',
      ),
      afterImage: MemoryImage(base64Decode(widget.geminiImageData!)),
      initialPosition: _sliderValue,
      sliderColor: const Color(0xFF6C63FF),
      sliderThickness: 4.0,
      // onChanged: (value) {
      //   setState(() {
      //     _sliderValue = value;
      //   });
      // },
    );
  }

  /// Builds the action buttons for download, share, and save
  Widget _buildActionButtons() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Save to Gallery Button
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.download, color: Colors.white, size: 24),
            onPressed: _isSaving ? null : _downloadToGallery,
          ),
        ),
        const SizedBox(width: 12),

        // Share Button
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(12),
            // boxShadow: [
            //   BoxShadow(
            //     color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
            //     blurRadius: 8,
            //     offset: const Offset(0, 4),
            //   ),
            // ],
          ),
          child: IconButton(
            icon: const Icon(Icons.share, color: Colors.white, size: 24),
            onPressed: _shareMockup,
          ),
        ),
        const SizedBox(width: 12),

        // Save to Database Button
        Container(
          decoration: BoxDecoration(
            color: _isSaved
                ? Colors.green.withValues(alpha: 0.8)
                : Colors.orange.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(12),
            // boxShadow: [
            //   BoxShadow(
            //     color: (_isSaved ? Colors.green : Colors.orange).withValues(alpha:
            //       0.3,
            //     ),
            //     blurRadius: 8,
            //     offset: const Offset(0, 4),
            //   ),
            // ],
          ),
          child: IconButton(
            icon: Icon(
              _isSaved ? Icons.check : Icons.bookmark,
              color: Colors.white,
              size: 24,
            ),
            onPressed: _isSaved ? null : _saveToDatabase,
          ),
        ),
      ],
    );
  }

  /// Builds the loading state UI
  Widget _buildLoadingState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(40),
        margin: const EdgeInsets.all(20),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated T-shirt with Magic Stars
            Stack(
              alignment: Alignment.center,
              children: [
                // Animated T-shirt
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
            const SizedBox(height: 32),
            Text(
              'Generating your mockup...',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'This may take a few moments',
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[300]),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the custom header with back button and share functionality
  Widget _buildCustomHeader() {
    return Container(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
          ),
          const SizedBox(width: 16),
          Spacer(),
          // Expanded(
          //   child: Text(
          //     'Your Mockup',
          //     style: GoogleFonts.poppins(
          //       fontSize: 24,
          //       fontWeight: FontWeight.bold,
          //       color: Colors.white,
          //     ),
          //   ),
          // ),
          // Enhanced Action Buttons
          if (!_isPolling) _buildActionButtons(),
        ],
      ),
    );
  }

  /// Builds the empty state UI
  Widget _buildEmptyState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported,
                size: 64,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No mockups generated',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows enhanced full screen viewer with interactive controls
  void _showFullScreenViewer() {
    if (widget.geminiImageData == null) return;

    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            _EnhancedFullScreenViewer(
              imageData: widget.geminiImageData!,
              title: '${widget.product.title}',
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  /// Navigates to the dedicated before/after screen
  void _navigateToBeforeAfterScreen() {
    if (widget.geminiImageData == null) return;

    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            BeforeAfterScreen(
              geminiImageData: widget.geminiImageData!,
              product: widget.product,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  /// Downloads image to device gallery with enhanced permissions
  Future<void> _downloadToGallery() async {
    if (widget.geminiImageData == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      // Show loading message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saving to gallery...'),
          duration: Duration(seconds: 1),
        ),
      );

      // Request storage permissions
      PermissionStatus status;
      if (Platform.isAndroid) {
        status = await Permission.storage.request();
        if (Platform.isAndroid && await Permission.photos.isDenied) {
          await Permission.photos.request();
        }
      } else if (Platform.isIOS) {
        status = await Permission.photos.request();
      } else {
        status = PermissionStatus.granted;
      }

      if (!status.isGranted) {
        throw Exception('Storage permission denied');
      }

      // Convert base64 to bytes
      final bytes = base64Decode(widget.geminiImageData!);

      // Get appropriate directory
      Directory? directory;
      if (Platform.isAndroid) {
        // Try to get the Downloads directory
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          directory = Directory(
            '${externalDir.path.split('/Android')[0]}/Download',
          );
        }
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
      }

      if (directory == null) {
        directory = await getApplicationDocumentsDirectory();
      }

      // Create directory if it doesn't exist
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      // Generate filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName =
          'mockit_${widget.product.title?.replaceAll(' ', '_')}_$timestamp.png';
      final filePath = '${directory.path}/$fileName';

      // Save file
      final file = File(filePath);
      await file.writeAsBytes(bytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Image saved to gallery!'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'View',
              textColor: Colors.white,
              onPressed: () {
                // You could add functionality to open the gallery here
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  /// Saves mockup to SQLite database
  Future<void> _saveToDatabase() async {
    if (widget.geminiImageData == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final creation = Creation(
        title:
            '${widget.product.title ?? 'Product'} - ${widget.variant.name ?? 'Variant'}',
        imageData: widget.geminiImageData!,
        productType: widget.product.title ?? 'Unknown Product',
        variant: widget.variant.name ?? 'Unknown Variant',
        createdAt: DateTime.now(),
        taskKey: widget.taskKey,
      );

      await DatabaseService.insertCreation(creation);

      if (mounted) {
        setState(() {
          _isSaved = true;
          _isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Saved to your creations!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Enhanced share functionality with better error handling
  Future<void> _shareMockup() async {
    if (widget.geminiImageData == null) return;

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preparing image for sharing...')),
      );

      // Create temporary file
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'mockit_share_${DateTime.now().millisecondsSinceEpoch}.png';
      final filePath = '${tempDir.path}/$fileName';
      final file = File(filePath);

      // Write image data to file
      final bytes = base64Decode(widget.geminiImageData!);
      await file.writeAsBytes(bytes);

      // Share the file
      final XFile xFile = XFile(filePath);
      await Share.shareXFiles([
        xFile,
      ], sharePositionOrigin: const Rect.fromLTWH(0, 0, 100, 100));

      // Clean up temporary file
      await Future.delayed(const Duration(seconds: 5));
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      // Fallback: try to share as text if file sharing fails
      try {
        await Share.share(
          'I created an awesome mockup with MockIt! 🎨\\n\\nProduct: ${widget.product.title ?? 'Product'}\\nVariant: ${widget.variant.name ?? 'Variant'}',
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

/// Enhanced Full Screen Viewer with interactive controls
class _EnhancedFullScreenViewer extends StatefulWidget {
  final String imageData;
  final String title;

  const _EnhancedFullScreenViewer({
    required this.imageData,
    required this.title,
  });

  @override
  State<_EnhancedFullScreenViewer> createState() =>
      _EnhancedFullScreenViewerState();
}

class _EnhancedFullScreenViewerState extends State<_EnhancedFullScreenViewer> {
  final TransformationController _transformationController =
      TransformationController();
  bool _showControls = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _startHideTimer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _transformationController.dispose();
    super.dispose();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startHideTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Interactive Image Viewer
          GestureDetector(
            onTap: _toggleControls,
            child: InteractiveViewer(
              transformationController: _transformationController,
              minScale: 1.0,
              maxScale: 5.0,
              boundaryMargin: const EdgeInsets.all(100),
              child: Center(
                child: Image.memory(
                  base64Decode(widget.imageData),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),

          // Animated Controls Overlay
          AnimatedOpacity(
            opacity: _showControls ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.7),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
              child: Column(
                children: [
                  // Top App Bar
                  SafeArea(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          // Close Button
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ),

                          // Title
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                widget.title,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),

                          // Zoom Reset Button
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.zoom_out_map,
                                color: Colors.white,
                              ),
                              onPressed: () {
                                _transformationController.value =
                                    Matrix4.identity();
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Bottom Controls
                  SafeArea(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Download Button
                          _buildControlButton(
                            icon: Icons.download,
                            label: 'Download',
                            onPressed: () => _downloadFromViewer(),
                          ),

                          // Share Button
                          _buildControlButton(
                            icon: Icons.share,
                            label: 'Share',
                            onPressed: () => _shareFromViewer(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 20),
        label: Text(
          label,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Future<void> _downloadFromViewer() async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Downloading...')));

      // Request permissions
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        throw Exception('Storage permission denied');
      }

      // Save to temporary directory first
      final tempDir = await getTemporaryDirectory();
      final fileName = 'mockit_${DateTime.now().millisecondsSinceEpoch}.png';
      final filePath = '${tempDir.path}/$fileName';
      final file = File(filePath);

      final bytes = base64Decode(widget.imageData);
      await file.writeAsBytes(bytes);

      // Move to appropriate directory
      Directory? saveDir;
      if (Platform.isAndroid) {
        final externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          saveDir = Directory(
            '${externalDir.path.split('/Android')[0]}/Download',
          );
        }
      } else {
        saveDir = await getApplicationDocumentsDirectory();
      }

      if (saveDir != null) {
        if (!await saveDir.exists()) {
          await saveDir.create(recursive: true);
        }

        final finalPath = '${saveDir.path}/$fileName';
        await file.rename(finalPath);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _shareFromViewer() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'mockit_share_${DateTime.now().millisecondsSinceEpoch}.png';
      final filePath = '${tempDir.path}/$fileName';
      final file = File(filePath);

      final bytes = base64Decode(widget.imageData);
      await file.writeAsBytes(bytes);

      final XFile xFile = XFile(filePath);
      await Share.shareXFiles([
        xFile,
      ], text: 'Check out this awesome mockup I created with MockIt! 🎨');

      // Clean up
      await Future.delayed(const Duration(seconds: 5));
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Share failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _FullScreenImageViewer extends StatefulWidget {
  final String imageUrl;
  final String title;

  const _FullScreenImageViewer({required this.imageUrl, required this.title});

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  final TransformationController _transformationController =
      TransformationController();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: EdgeInsets.zero,
      backgroundColor: Colors.black,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,

          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: InteractiveViewer(
          transformationController: _transformationController,
          minScale: 1.0,
          maxScale: 5.0,
          child: Center(
            child: CachedNetworkImage(
              imageUrl: widget.imageUrl,
              fit: BoxFit.contain,
              placeholder: (context, url) => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
              errorWidget: (context, url, error) => const Center(
                child: Icon(Icons.error, size: 48, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
