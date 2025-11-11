import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/pexels_service.dart';
import '../services/home_screen_service.dart';
import 'wallpaper_detail_screen.dart';

class WallpaperScreen extends StatefulWidget {
  const WallpaperScreen({super.key});

  @override
  State<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends State<WallpaperScreen> {
  List<dynamic> _wallpapers = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMoreData = true;
  String _searchQuery = 'wallpapers';
  int _currentPage = 1;
  int _displayPage = 1; // Add a separate variable for display
  int _totalHits = 0;
  final int _perPage = 20;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = '';
    _loadWallpapers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWallpapers({
    bool loadMore = false,
    bool forceRefresh = false,
  }) async {
    // If we're not loading more and data is cached, use cached data
    if (!loadMore &&
        !forceRefresh &&
        HomeScreenService.isDataCached() &&
        HomeScreenService.getCachedQuery() == _searchQuery) {
      if (mounted) {
        setState(() {
          _wallpapers = List.from(HomeScreenService.getCachedWallpapers());
          _totalHits = HomeScreenService.getCachedTotalHits();
          _isLoading = false;
          _hasMoreData =
              _wallpapers.length < _totalHits && _wallpapers.length < 500;
        });
      }
      return;
    }

    if (loadMore && (_isLoading || _isLoadingMore || !_hasMoreData)) return;

    setState(() {
      if (loadMore) {
        _isLoadingMore = true;
      } else {
        _isLoading = true;
        _currentPage = 1; // Reset to first page for new searches
        _displayPage = 1; // Reset display page as well
        if (!forceRefresh && !HomeScreenService.isDataCached()) {
          _wallpapers = [];
        }
        _hasMoreData = true;
        _totalHits = 0;
      }
    });

    try {
      // Add double quotes around the query
      final quotedQuery = '"$_searchQuery"';

      // Use only the Pexels service to fetch wallpapers
      final result = await PexelsService.fetchWallpapersBySearch(
        quotedQuery,
        _perPage,
        _currentPage,
      );

      final List hits = result['hits'];
      final int totalHits = result['totalHits'] ?? 0;

      // Check if the widget is still mounted before updating state
      if (mounted) {
        setState(() {
          if (loadMore) {
            _wallpapers.addAll(hits);
            _isLoadingMore = false;
            // Check if we've reached the end of available data
            // The API limits to 500 total hits per query, so we check against that
            if (hits.isEmpty ||
                _wallpapers.length >= totalHits ||
                _wallpapers.length >= 500) {
              _hasMoreData = false;
            }
          } else {
            _wallpapers = hits;
            _totalHits = totalHits;
            _isLoading = false;
            _hasMoreData =
                hits.isNotEmpty &&
                hits.length >= _perPage &&
                _wallpapers.length < 500 &&
                _wallpapers.length < totalHits;
          }
          // Update display page to match current page
          _displayPage = _currentPage;
          // Increment page number AFTER loading data
          _currentPage++;
        });

        // Update cache with new data
        HomeScreenService.updateCache(_wallpapers, _searchQuery, _totalHits);
      }
    } catch (error) {
      // Check if the widget is still mounted before updating state
      if (mounted) {
        setState(() {
          if (loadMore) {
            _isLoadingMore = false;
          } else {
            _isLoading = false;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load wallpapers: $error')),
        );
      }
    }
  }

  Future<void> _performSearch() async {
    // Check if the widget is still mounted before updating state
    if (mounted) {
      setState(() {
        final userInput = _searchController.text.trim();
        // Use only the user input for search (no default prompt added)
        _searchQuery = userInput.isEmpty ? 'wallpapers' : userInput;
      });
      _loadWallpapers(forceRefresh: true);
    }
  }

  void _checkForPagination(int? currentIndex) {
    // Update current index for pagination display
    if (currentIndex != null) {
      // Load more images when we reach the 17th image out of 20
      if (_wallpapers.length - currentIndex <= 3 &&
          _hasMoreData &&
          !_isLoadingMore) {
        _loadWallpapers(loadMore: true);
      }
    }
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
              // Header with back button and title
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Design Gallery',
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // Search bar with modern design
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      hintStyle: GoogleFonts.poppins(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 16,
                      ),
                      border: InputBorder.none,
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.white70,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 15,
                      ),
                    ),
                    onSubmitted: (_) => _performSearch(),
                  ),
                ),
              ),
              // const SizedBox(height: 20),

              // Content area with wallpaper swiper
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),

                  child: _isLoading && _wallpapers.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF6C63FF),
                          ),
                        )
                      : _wallpapers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image_search_outlined,
                                size: 64,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No images found',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Stack(
                          children: [
                            Column(
                              children: [
                                Expanded(
                                  child: CardSwiper(
                                    cardsCount: _wallpapers.length,
                                    onSwipe:
                                        (
                                          previousIndex,
                                          currentIndex,
                                          direction,
                                        ) {
                                          // Check if we need to load more images
                                          _checkForPagination(currentIndex);
                                          // Handle swipe events if needed
                                          return true;
                                        },
                                    cardBuilder:
                                        (
                                          context,
                                          index,
                                          horizontalThresholdPercentage,
                                          verticalThresholdPercentage,
                                        ) {
                                          final wallpaper = _wallpapers[index];
                                          return GestureDetector(
                                            onTap: () {
                                              // Check if the widget is still mounted before navigating
                                              if (mounted) {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        WallpaperDetailScreen(
                                                          // Use Pexels image URL structure
                                                          imageUrl:
                                                              wallpaper['src']['large2x'],
                                                          category:
                                                              'wallpapers', // Default category for home screen images
                                                        ),
                                                  ),
                                                );
                                              }
                                            },
                                            child: Center(
                                              child: Container(
                                                height:
                                                    MediaQuery.of(
                                                      context,
                                                    ).size.height *
                                                    0.6, // 60% of screen height
                                                width:
                                                    MediaQuery.of(
                                                      context,
                                                    ).size.width *
                                                    0.85, // 85% of screen width
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.4,
                                                          ),
                                                      blurRadius: 15,
                                                      offset: const Offset(
                                                        0,
                                                        8,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  child: Image.network(
                                                    // Use Pexels image URL structure
                                                    wallpaper['src']['large2x'],
                                                    fit: BoxFit
                                                        .cover, // Changed to contain for proper vertical display
                                                    loadingBuilder:
                                                        (
                                                          context,
                                                          child,
                                                          loadingProgress,
                                                        ) {
                                                          // Show a subtle loading indicator only
                                                          if (loadingProgress ==
                                                              null)
                                                            return child;
                                                          return Container(
                                                            color: Colors
                                                                .grey[900],
                                                            child: Center(
                                                              child: CircularProgressIndicator(
                                                                value:
                                                                    loadingProgress
                                                                            .expectedTotalBytes !=
                                                                        null
                                                                    ? loadingProgress
                                                                              .cumulativeBytesLoaded /
                                                                          loadingProgress
                                                                              .expectedTotalBytes!
                                                                    : null,
                                                                color:
                                                                    const Color(
                                                                      0xFF6C63FF,
                                                                    ),
                                                                strokeWidth: 2,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                    errorBuilder: (context, error, stackTrace) {
                                                      return Container(
                                                        color: Colors.grey[900],
                                                        child: Center(
                                                          child: Column(
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            children: [
                                                              Icon(
                                                                Icons
                                                                    .error_outline,
                                                                color: Colors
                                                                    .white70,
                                                                size: 48,
                                                              ),
                                                              const SizedBox(
                                                                height: 8,
                                                              ),
                                                              Text(
                                                                'Image not available',
                                                                style: GoogleFonts.poppins(
                                                                  color: Colors
                                                                      .white70,
                                                                  fontSize: 14,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      );
                                                    },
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
                            // Show loading indicator overlay when loading more
                            if (_isLoadingMore)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF6C63FF),
                                    strokeWidth: 3,
                                  ),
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
    );
  }
}
