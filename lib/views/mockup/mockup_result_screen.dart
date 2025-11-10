import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import 'dart:async';

import '../../models/mockup/product_model.dart';
import '../../viewmodels/mockup_provider.dart';

class MockupResultScreen extends StatefulWidget {
  final String taskKey;
  final Product product;
  final Variant variant;

  const MockupResultScreen({
    super.key,
    required this.taskKey,
    required this.product,
    required this.variant,
  });

  @override
  State<MockupResultScreen> createState() => _MockupResultScreenState();
}

class _MockupResultScreenState extends State<MockupResultScreen> {
  Timer? _pollTimer;
  bool _isPolling = true;

  @override
  void initState() {
    super.initState();
    _startPolling();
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

              // Main Content
              Expanded(
                child: Consumer<MockupProvider>(
                  builder: (context, provider, child) {
                    if (provider.error != null) {
                      return _buildErrorState(provider.error!);
                    }

                    final result = provider.mockupResult;
                    if (result == null) {
                      return _buildLoadingState();
                    }

                    final status = result['status'];

                    if (status == 'pending' || status == 'processing') {
                      return _buildLoadingState();
                    }

                    if (status == 'failed') {
                      return _buildFailedState();
                    }

                    // Status is completed
                    final mockups = result['mockups'] as List?;
                    if (mockups == null || mockups.isEmpty) {
                      return _buildEmptyState();
                    }

                    return _buildMockupGallery(mockups);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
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
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Your Mockup',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          if (!_isPolling)
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF6C63FF).withOpacity(0.8),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6C63FF).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(Icons.share, color: Colors.white, size: 24),
                onPressed: _shareMockup,
              ),
            ),
        ],
      ),
    );
  }

  /// Builds the error state UI
  Widget _buildErrorState(String error) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.red.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[400],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Error generating mockup',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                error,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[300],
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),
            Container(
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
                onPressed: () {
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  'Go Back',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the failed state UI
  Widget _buildFailedState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.red.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[400],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Mockup generation failed',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 32),
            Container(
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
                onPressed: () {
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  'Try Again',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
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
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.2),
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

  /// Builds the mockup gallery UI with generated images
  Widget _buildMockupGallery(List mockups) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Mockup Images
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: mockups.map((mockup) {
                // Try different possible URL fields
                String? mockupUrl = mockup['mockup_url'];
                if (mockupUrl == null &&
                    mockup['extra'] != null &&
                    (mockup['extra'] as List).isNotEmpty) {
                  final extra = mockup['extra'][0];
                  mockupUrl = extra['url'];
                }

                // if (mockupUrl == null) {
                //   // Fallback - create a placeholder for now
                //   mockupUrl =
                //       'https://via.placeholder.com/800x600/6C63FF/FFFFFF?text=Mockup+Generated';
                // }

                final String displayName =
                    mockup['display_name'] ?? mockup['placement'] ?? 'Mockup';

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          child: GestureDetector(
                            onTap: () => _showFullScreenPreview(
                              context,
                              mockupUrl!,
                              displayName,
                            ),
                            child: Stack(
                              children: [
                                CachedNetworkImage(
                                  imageUrl: mockupUrl!,
                                  fit: BoxFit.contain,
                                  placeholder: (context, url) => Container(
                                    height: 400,
                                    color: Colors.grey[900],
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                        height: 400,
                                        color: Colors.grey[900],
                                        child: const Icon(
                                          Icons.error,
                                          size: 48,
                                        ),
                                      ),
                                ),
                                Positioned(
                                  top: 16,
                                  right: 16,
                                  // full screen preview
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.5,
                                      ),
                                      borderRadius: BorderRadius.circular(90),
                                    ),
                                    child: IconButton(
                                      icon: const Icon(Icons.fullscreen),
                                      onPressed: () => _showFullScreenPreview(
                                        context,
                                        mockupUrl!,
                                        displayName,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    // Check if mockupUrl is not null before downloading
                                    if (mockupUrl != null) {
                                      _downloadMockupImage(
                                        mockupUrl,
                                        displayName,
                                      );
                                    } else {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Unable to download: Invalid image URL',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.download),
                                  label: const Text('Download'),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: Colors.white, // White border
                                    ),
                                    foregroundColor: Colors.white, // White text
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Create Another Button
          Padding(
            padding: const EdgeInsets.all(24),
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              icon: const Icon(Icons.add, color: Colors.white), // White icon
              label: const Text(
                'Create Another Mockup',
                style: TextStyle(color: Colors.white),
              ), // White text
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: const Color(
                  0xFF6C63FF,
                ), // Purple background to match theme
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Shows full screen preview of mockup image
  void _showFullScreenPreview(
    BuildContext context,
    String imageUrl,
    String title,
  ) {
    showDialog(
      context: context,
      barrierColor: Colors.black,
      builder: (BuildContext context) {
        return _FullScreenImageViewer(imageUrl: imageUrl, title: title);
      },
    );
  }

  /// Downloads the mockup image to device Download directory
  Future<void> _downloadMockupImage(String imageUrl, String fileName) async {
    try {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Downloading')));
      }

      // Request storage permission
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permission denied to save image')),
          );
        }
        return;
      }

      // Download image data
      final response = await http.get(Uri.parse(imageUrl));

      if (response.statusCode == 200) {
        // Get the Download directory
        Directory? downloadDir;

        if (Platform.isAndroid) {
          // For Android, get the Download directory
          final externalDir = await getExternalStorageDirectory();
          if (externalDir != null) {
            // Navigate to the Download directory
            downloadDir = Directory(
              '${externalDir.path.split('/Android')[0]}/Download',
            );
          }
        } else if (Platform.isIOS) {
          // For iOS, use the documents directory
          downloadDir = await getApplicationDocumentsDirectory();
        } else {
          // For other platforms, use the documents directory
          downloadDir = await getApplicationDocumentsDirectory();
        }

        if (downloadDir != null) {
          // Create directory if it doesn't exist
          if (!(await downloadDir.exists())) {
            await downloadDir.create(recursive: true);
          }

          // Create a file name
          final sanitizedFileName = fileName.replaceAll(
            RegExp(r'[^\w\s\.-]'),
            '_',
          );
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final filePath =
              '${downloadDir.path}/${sanitizedFileName}_$timestamp.png';

          // Write image data to file
          final file = File(filePath);
          await file.writeAsBytes(response.bodyBytes);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Image saved to: $filePath')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to access download directory'),
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to download image: ${response.statusCode}'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to download image: $e')));
      }
    }
  }

  /// Shares the first mockup image
  Future<void> _shareMockup() async {
    try {
      final mockupProvider = Provider.of<MockupProvider>(
        context,
        listen: false,
      );
      final result = mockupProvider.mockupResult;

      if (result != null &&
          result['mockups'] != null &&
          result['mockups'].isNotEmpty) {
        final mockups = result['mockups'] as List;
        final firstMockup = mockups.first;
        final imageUrl = firstMockup['mockup_url'] as String?;

        if (imageUrl != null) {
          // Show loading indicator
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Preparing image for sharing...')),
          );

          // Download image data
          final response = await http.get(Uri.parse(imageUrl));

          if (response.statusCode == 200) {
            // Create a temporary file
            final tempDir = await getTemporaryDirectory();
            final fileName =
                'mockup_${DateTime.now().millisecondsSinceEpoch}.png';
            final filePath = '${tempDir.path}/$fileName';
            final file = File(filePath);

            // Write image data to file
            await file.writeAsBytes(response.bodyBytes);

            // Share the file with error handling
            try {
              final XFile xFile = XFile(filePath);
              await Share.shareXFiles([
                xFile,
              ], text: 'Check out this awesome mockup I created!');
            } catch (shareError) {
              // Fallback: copy URL to clipboard
              await Clipboard.setData(ClipboardData(text: imageUrl));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Sharing failed. Image URL copied to clipboard instead.',
                    ),
                  ),
                );
              }
            }
          } else {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Failed to download image for sharing'),
                ),
              );
            }
          }
        } else {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No image available to share')),
            );
          }
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No mockup available to share')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to share mockup: $e')));
      }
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
  double _currentScale = 1.0;

  /// Zooms in the image viewer
  void _zoomIn() {
    final newScale = (_currentScale * 1.5).clamp(1.0, 5.0);
    _setZoom(newScale);
  }

  /// Zooms out the image viewer
  void _zoomOut() {
    final newScale = (_currentScale / 1.5).clamp(1.0, 5.0);
    _setZoom(newScale);
  }

  /// Sets the zoom level for the image viewer
  void _setZoom(double scale) {
    setState(() {
      _currentScale = scale;
      _transformationController.value = Matrix4.diagonal3Values(
        scale,
        scale,
        1.0,
      );
    });
  }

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
