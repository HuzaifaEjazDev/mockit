import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:wallpapers/views/wallpaper_detail_screen.dart';
import '../views/mockup/mockup_updated_flow_screen.dart';
import '../views/settings_screen.dart';
import '../views/your_creations_screen.dart';
import '../views/wallpaper_screen.dart';
import '../views/paywall_screen.dart';
import '../services/pexels_service.dart';
import '../services/pixabay_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // App Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onLongPress: () async {
                          // Debug: Reset onboarding
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.remove('onboarding_completed');
                          await prefs.remove('has_rated');
                          await prefs.remove('user_rating');
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Onboarding reset! Restart app to see it again.',
                                  style: GoogleFonts.poppins(),
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        },
                        child: Text(
                          'MockIt!',
                          style: GoogleFonts.poppins(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Create Mockups',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  // const SizedBox(height: 30),

                  // Create Mockup Container
                  _CreateMockupCard(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MockupUpdatedFlowScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // Your Creations and Settings Row
                  Row(
                    children: [
                      Expanded(
                        child: _SmallCard(
                          imagePath: 'assets/images/history.png',
                          title: 'Your Creations',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const YourCreationsScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: _SmallCard(
                          imagePath: 'assets/images/settings.png',
                          title: 'Settings',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SettingsScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Pick Design Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pick Design',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const WallpaperScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'View More',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  // Design Grid (2x2)
                  const _DesignGrid(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Create Mockup Card Widget
class _CreateMockupCard extends StatelessWidget {
  final VoidCallback onTap;

  const _CreateMockupCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: MediaQuery.of(context).size.width,
        // decoration: BoxDecoration(
        //   image: DecorationImage(
        //     image: AssetImage('assets/images/design_container.png'),
        //     fit: BoxFit.contain,
        //   ),
        // ),
        child: Stack(
          children: [
            Image.asset(
              'assets/images/design_container.png',
              // width: double.infinity,
              // height: double.infinity,
              fit: BoxFit.cover,
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 40, left: 30),
                  child: Text(
                    'Create\nMockups',
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        // child: ClipRRect(
        //   borderRadius: BorderRadius.circular(25),
        //   child: Padding(
        //     padding: const EdgeInsets.all(24.0),
        //     child: Column(
        //       crossAxisAlignment: CrossAxisAlignment.start,
        //       mainAxisAlignment: MainAxisAlignment.center,
        //       children: [
        //         Text(
        //           'Create\nMockup',
        //           style: GoogleFonts.poppins(
        //             fontSize: 36,
        //             fontWeight: FontWeight.bold,
        //             color: Colors.white,
        //             height: 1.2,
        //           ),
        //         ),
        //       ],
        //     ),
        //   ),
        // ),
      ),
    );
  }
}

// Small Card Widget for Creations and Settings
class _SmallCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final VoidCallback onTap;

  const _SmallCard({
    required this.imagePath,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        child: Stack(
          children: [
            Image.asset(imagePath, fit: BoxFit.cover),
            Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Design Grid Widget
class _DesignGrid extends StatefulWidget {
  const _DesignGrid();

  @override
  State<_DesignGrid> createState() => _DesignGridState();
}

class _DesignGridState extends State<_DesignGrid> {
  List<dynamic> _wallpapers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRandomWallpapers();
  }

  Future<void> _loadRandomWallpapers() async {
    try {
      // Define a broader set of search terms for more variety
      final searchTerms = [
        'abstract',
        'nature',
        'art',
        'design',
        'pattern',
        'texture',
        'gradient',
        'geometric',
        'colorful',
        'vintage',
        'creative',
      ];

      // Shuffle search terms for randomness
      searchTerms.shuffle();

      List<dynamic> wallpapers = [];
      final Set<String> usedUrls = {}; // Track URLs to avoid duplicates

      // Fetch multiple wallpapers per category to ensure variety
      for (int i = 0; i < 4 && wallpapers.length < 4; i++) {
        try {
          // Use random search term instead of fixed categories
          final searchTerm = searchTerms[i];

          // Fetch more wallpapers from each service to have options
          List<dynamic> candidates = [];

          // Try Pexels first
          try {
            final pexelsResult = await PexelsService.fetchWallpapersByCategory(
              searchTerm,
              10, // Fetch 10 to have variety
            );
            candidates.addAll(pexelsResult);
          } catch (e) {
            // Continue to Pixabay if Pexels fails
          }

          // Try Pixabay if we need more candidates
          if (candidates.length < 5) {
            try {
              final pixabayResult =
                  await PixabayService.fetchWallpapersByCategory(
                    searchTerm,
                    10, // Fetch 10 to have variety
                  );
              candidates.addAll(pixabayResult);
            } catch (e) {
              // Continue if both fail
            }
          }

          // Shuffle candidates and pick a unique one
          candidates.shuffle();
          for (final candidate in candidates) {
            final imageUrl = _getImageUrl(candidate);
            if (imageUrl.isNotEmpty && !usedUrls.contains(imageUrl)) {
              wallpapers.add(candidate);
              usedUrls.add(imageUrl);
              break; // Found a unique wallpaper
            }
          }
        } catch (e) {
          // If this search term fails, continue to next
          continue;
        }
      }

      // If we still don't have enough wallpapers, try generic terms
      while (wallpapers.length < 4) {
        try {
          final result = await PexelsService.fetchWallpapersByCategory(
            'art',
            20, // Fetch more to find unique ones
          );
          result.shuffle();
          for (final candidate in result) {
            final imageUrl = _getImageUrl(candidate);
            if (imageUrl.isNotEmpty && !usedUrls.contains(imageUrl)) {
              wallpapers.add(candidate);
              usedUrls.add(imageUrl);
              break;
            }
          }
          break; // Exit after one attempt
        } catch (e) {
          break; // Exit if even this fails
        }
      }

      if (mounted) {
        setState(() {
          _wallpapers = wallpapers.take(4).toList(); // Ensure max 4
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getImageUrl(dynamic wallpaper) {
    if (wallpaper == null) return '';

    // Check if it's from Pexels (has 'src' field)
    if (wallpaper.containsKey('src')) {
      return wallpaper['src']['medium'] ?? wallpaper['src']['large'] ?? '';
    }
    // Check if it's from Pixabay (has 'webformatURL' field)
    else if (wallpaper.containsKey('webformatURL')) {
      return wallpaper['webformatURL'] ?? wallpaper['largeImageURL'] ?? '';
    }

    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: _isLoading,
      enableSwitchAnimation: true,
      containersColor: Colors.white.withValues(alpha: 0.1),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 15,
          mainAxisSpacing: 15,
          childAspectRatio: 1,
        ),
        itemCount: 4,
        itemBuilder: (context, index) {
          final wallpaper = index < _wallpapers.length
              ? _wallpapers[index]
              : null;
          final imageUrl = _getImageUrl(wallpaper);

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => WallpaperDetailScreen(
                    imageUrl: imageUrl,
                    category: 'Nature',
                  ),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    offset: const Offset(0, 5),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: const Color(0xFF2a3a4a),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF6C63FF),
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) {
                          return Container(
                            color: const Color(0xFF2a3a4a),
                            child: const Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.white54,
                                size: 40,
                              ),
                            ),
                          );
                        },
                        memCacheWidth: 400,
                        memCacheHeight: 400,
                      )
                    : Container(
                        color: const Color(0xFF2a3a4a),
                        child: const Center(
                          child: Icon(
                            Icons.image,
                            color: Colors.white54,
                            size: 40,
                          ),
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
