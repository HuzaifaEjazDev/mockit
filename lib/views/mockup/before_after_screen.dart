import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:compare_image_slider/compare_image_slider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import '../../models/mockup/product_model.dart';

class BeforeAfterScreen extends StatefulWidget {
  final String geminiImageData;
  final Product product;

  const BeforeAfterScreen({
    super.key,
    required this.geminiImageData,
    required this.product,
  });

  @override
  State<BeforeAfterScreen> createState() => _BeforeAfterScreenState();
}

class _BeforeAfterScreenState extends State<BeforeAfterScreen> {
  double _sliderValue = 0.5;
  bool _isPlaying = false;
  late Future<File> _imageFileFuture;

  @override
  void initState() {
    super.initState();
    _imageFileFuture = _createImageFile();
  }

  Future<File> _createImageFile() async {
    try {
      final Uint8List imageBytes = base64Decode(widget.geminiImageData);
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
        '${tempDir.path}/temp_image_${DateTime.now().millisecondsSinceEpoch}.png',
      );

      await tempFile.writeAsBytes(imageBytes);
      return tempFile;
    } catch (e) {
      debugPrint('Error creating image file: $e');
      rethrow;
    }
  }

  @override
  void dispose() {
    super.dispose();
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
              // Header
              _buildHeader(),

              // Before/After Comparison
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: _buildBeforeAfterComparison(),
                  ),
                ),
              ),

              // Bottom Controls
              _buildBottomControls(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Before & After',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBeforeAfterComparison() {
    return FutureBuilder<File>(
      future: _imageFileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.white,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Failed to load image',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return CompareImageSlider(
          beforeImage: AssetImage(
            widget.product.image ?? 'assets/mockups/tshirt_mockup.png',
          ),
          afterImage: FileImage(snapshot.data!),
          initialPosition: _sliderValue,
          sliderColor: const Color(0xFF6C63FF),
          sliderThickness: 4.0,
          // onChanged: (value) {
          //   setState(() {
          //     _sliderValue = value;
          //   });
          // },
        );
      },
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Slider Info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Before',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${(_sliderValue * 100).toInt()}%',
                style: GoogleFonts.poppins(
                  color: const Color(0xFF6C63FF),
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'After',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Control Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Play/Stop Animation Button
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: Icon(
                    _isPlaying ? Icons.stop : Icons.play_arrow,
                    color: Colors.white,
                    size: 24,
                  ),
                  onPressed: _togglePlayAnimation,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _togglePlayAnimation() {
    setState(() {
      _isPlaying = !_isPlaying;
    });

    if (_isPlaying) {
      _animateSlider(0.0, 1.0, const Duration(seconds: 2), Curves.easeInOut);
    }
  }

  Future<void> _animateSlider(
    double from,
    double to,
    Duration duration,
    Curve curve,
  ) async {
    final steps = (duration.inMilliseconds / 16).round(); // ~60fps
    for (int i = 0; i <= steps; i++) {
      if (!_isPlaying) break;

      final double t = i / steps;
      final double curvedT = curve.transform(t);
      final double currentValue = from + (to - from) * curvedT;

      if (mounted) {
        setState(() {
          _sliderValue = currentValue;
        });
      }

      await Future.delayed(const Duration(milliseconds: 16));
    }

    // For regular play animation, loop back
    if (_isPlaying) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (_isPlaying) {
        _animateSlider(to, from, duration, curve);
      }
    }
  }
}
