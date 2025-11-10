import 'package:flutter/material.dart';
import 'package:wallpaper/wallpaper.dart';
import '../widgets/cached_image.dart';
import 'mockup/mockup_updated_flow_screen.dart'; // Import the mockup screen

class WallpaperDetailScreen extends StatelessWidget {
  final String imageUrl;
  final String category;

  const WallpaperDetailScreen({
    super.key,
    required this.imageUrl,
    required this.category,
  });

  Future<void> _setWallpaper(BuildContext context) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          );
        },
      );

      // Download the image first
      final Stream<String> progressStream = Wallpaper.imageDownloadProgress(
        imageUrl,
      );

      // Wait for download to complete
      await progressStream.last;

      // Set the wallpaper to home screen
      final String result = await Wallpaper.homeScreen();

      // Hide loading indicator
      Navigator.of(context).pop();

      // Show success message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result), backgroundColor: Colors.green),
        );
      }
    } catch (error) {
      // Hide loading indicator
      Navigator.of(context).pop();

      // Show error message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to set wallpaper: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Function to show full-screen preview
  void _showFullScreenPreview(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenPreview(imageUrl: imageUrl),
      ),
    );
  }

  // Function to navigate to mockup screen with this image
  void _addToMockup(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            MockupUpdatedFlowScreen(preselectedImageUrl: imageUrl),
      ),
    );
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
                imageUrl: imageUrl,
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
                        onPressed: () => _addToMockup(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: const Text(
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
