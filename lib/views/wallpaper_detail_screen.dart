import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../widgets/cached_image.dart';
import 'mockup/mockup_updated_flow_screen.dart'; // Import the mockup screen

class WallpaperDetailScreen extends StatefulWidget {
  final String imageUrl;
  final String category;

  const WallpaperDetailScreen({
    super.key,
    required this.imageUrl,
    required this.category,
  });

  @override
  State<WallpaperDetailScreen> createState() => _WallpaperDetailScreenState();
}

class _WallpaperDetailScreenState extends State<WallpaperDetailScreen> {
  bool _isConverting = false;

  // Function to navigate to mockup screen with this image
  Future<void> _addToMockup(BuildContext context) async {
    setState(() {
      _isConverting = true;
    });

    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ],
            ),
          );
        },
      );

      // Download the image and convert to base64
      final response = await http.get(Uri.parse(widget.imageUrl));
      if (response.statusCode == 200) {
        // Image is downloaded successfully - the mockup screen will handle base64 conversion

        // Hide loading dialog
        Navigator.of(context).pop();

        // Navigate to mockup screen with the base64 data
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MockupUpdatedFlowScreen(
              preselectedImageUrl: widget.imageUrl, // Keep URL for reference
            ),
          ),
        );
      } else {
        throw Exception('Failed to download image: ${response.statusCode}');
      }
    } catch (e) {
      // Hide loading dialog if it's showing
      Navigator.of(context).pop();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error preparing image for mockup: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isConverting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        constraints: const BoxConstraints.expand(),
        decoration: const BoxDecoration(color: Colors.black),
        child: Stack(
          children: [
            // Full-screen image
            Center(
              child: CachedImage(
                imageUrl: widget.imageUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.contain,
              ),
            ),
            // Back button
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                    size: 30,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            // Add to Mockup button at top right

            // Preview and Set Wallpaper buttons
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: _isConverting
                            ? null
                            : () => _addToMockup(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isConverting
                              ? Colors.grey
                              : Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: _isConverting
                            ? const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text('Preparing...'),
                                ],
                              )
                            : const Text(
                                'Use In Mockup',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Full-screen preview widget that shows how wallpaper will look
class FullScreenPreview extends StatelessWidget {
  final String imageUrl;

  const FullScreenPreview({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          constraints: const BoxConstraints.expand(),
          child: CachedImage(
            imageUrl: imageUrl,
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
            fit: BoxFit.cover, // Cover to show how it would look as wallpaper
          ),
        ),
      ),
    );
  }
}
