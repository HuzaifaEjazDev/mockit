import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

/// Service class for handling Gemini API communications for mockup generation
class GeminiService {
  static const String _baseUrl = "https://generativelanguage.googleapis.com";
  static const String _apiKey =
      'AIzaSyDtV-SJXOdVurkVZ1mKv5Kwmn0KqQs1IYA'; // Replace with actual API key
  static const String _model = 'gemini-2.5-flash-image';

  /// Logs debug messages with timestamp
  static void _log(String message) {
    final timestamp = DateTime.now().toIso8601String();
    print('[GeminiService] $timestamp: $message');
  }

  /// Logs error messages with timestamp
  static void _logError(String message, [dynamic error]) {
    final timestamp = DateTime.now().toIso8601String();
    print('[GeminiService ERROR] $timestamp: $message');
    if (error != null) {
      print('[GeminiService ERROR] $timestamp: Error details: $error');
    }
  }

  /// Generates a mockup using Gemini API by combining reference and design images
  static Future<String> generateMockup({
    required File referenceImage,
    required File designImage,
    double scale = 100,
    double horizontalOffset = 0,
    double verticalOffset = 0,
    double rotation = 0,
    String selectedColor = '#FFFFFF',
    String selectedPosition = 'center',
    String selectedEnvironment = 'plain',
  }) async {
    _log('Starting mockup generation');
    _log(
      'Parameters: scale=$scale%, hOffset=$horizontalOffset%, vOffset=$verticalOffset%, rotation=$rotation°',
    );
    _log('Customization: color=$selectedColor, position=$selectedPosition, environment=$selectedEnvironment');

    try {
      // Validate input files
      if (!await referenceImage.exists()) {
        _logError('Reference image does not exist: ${referenceImage.path}');
        throw Exception(
          'Reference image file not found: ${referenceImage.path}',
        );
      }
      if (!await designImage.exists()) {
        _logError('Design image does not exist: ${designImage.path}');
        throw Exception('Design image file not found: ${designImage.path}');
      }

      _log('Reading image files');
      _log('Reference image: ${referenceImage.path}');
      _log('Design image: ${designImage.path}');

      // Read and encode images to base64
      final referenceBytes = await referenceImage.readAsBytes();
      final designBytes = await designImage.readAsBytes();

      final referenceBase64 = base64Encode(referenceBytes);
      final designBase64 = base64Encode(designBytes);

      _log(
        'Image sizes: reference=${referenceBytes.length} bytes, design=${designBytes.length} bytes',
      );
      _log(
        'Base64 sizes: reference=${referenceBase64.length} chars, design=${designBase64.length} chars',
      );

      // Determine MIME types
      final referenceMimeType = getMimeType(referenceImage.path);
      final designMimeType = getMimeType(designImage.path);

      _log('MIME types: reference=$referenceMimeType, design=$designMimeType');

      // Generate mockup using base64 data
      _log('Generating mockup with base64 data...');
      final result = await _generateWithBase64(
        referenceBase64,
        designBase64,
        referenceMimeType,
        designMimeType,
        scale,
        horizontalOffset,
        verticalOffset,
        rotation,
        selectedColor,
        selectedPosition,
        selectedEnvironment,
      );

      if (result == null) {
        throw Exception('Failed to generate mockup');
      }

      _log('Mockup generation completed successfully');
      return result;
    } catch (e) {
      _logError('Mockup generation failed', e);

      if (e.toString().contains('API_KEY')) {
        _logError('API key validation failed');
        throw Exception(
          'Invalid API key. Please check your Gemini API key configuration.',
        );
      } else if (e.toString().contains('quota')) {
        _logError('API quota exceeded');
        throw Exception('API quota exceeded. Please try again later.');
      } else if (e.toString().contains('rate limit')) {
        _logError('API rate limit exceeded');
        throw Exception(
          'API rate limit exceeded. Please try again in a few moments.',
        );
      }
      _logError('Unknown error during mockup generation', e);
      throw Exception('Failed to generate mockup: $e');
    }
  }

  /// Generate content using inline base64 data
  static Future<String?> _generateWithBase64(
    String referenceBase64,
    String designBase64,
    String referenceMimeType,
    String designMimeType,
    double scale,
    double horizontalOffset,
    double verticalOffset,
    double rotation,
    String selectedColor,
    String selectedPosition,
    String selectedEnvironment,
  ) async {
    try {
      _log('Generating mockup with inline base64 data...');

      // Create the prompt based on the cURL example
      final prompt = createPrompt(
        scale: scale,
        horizontalOffset: horizontalOffset,
        verticalOffset: verticalOffset,
        rotation: rotation,
        selectedColor: selectedColor,
        selectedPosition: selectedPosition,
        selectedEnvironment: selectedEnvironment,
      );

      // Create request payload according to the API documentation
      final requestBody = {
        "contents": [
          {
            "role": "user",
            "parts": [
              {
                "inlineData": {
                  "mimeType": referenceMimeType,
                  "data": referenceBase64,
                },
              },
              {
                "inlineData": {
                  "mimeType": designMimeType,
                  "data": designBase64,
                },
              },
              {"text": prompt},
            ],
          },
        ],
        "generationConfig": {
          "responseModalities": ["IMAGE"],
          "responseMimeType": "text/plain",
        },
        "safetySettings": [
          {"category": "HARM_CATEGORY_HARASSMENT", "threshold": "BLOCK_NONE"},
          {"category": "HARM_CATEGORY_HATE_SPEECH", "threshold": "BLOCK_NONE"},
          {
            "category": "HARM_CATEGORY_SEXUALLY_EXPLICIT",
            "threshold": "BLOCK_NONE",
          },
          {
            "category": "HARM_CATEGORY_DANGEROUS_CONTENT",
            "threshold": "BLOCK_NONE",
          },
          {
            "category": "HARM_CATEGORY_CIVIC_INTEGRITY",
            "threshold": "BLOCK_NONE",
          },
        ],
      };

      _log('Sending request to Gemini API model: $_model');

      // Make the API request
      final response = await http.post(
        Uri.parse(
          '$_baseUrl/v1beta/models/$_model:generateContent?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode != 200) {
        _logError('API request failed with status: ${response.statusCode}');
        _logError('Response body: ${response.body}');
        return null;
      }

      _log('Received response from Gemini API');

      // Parse the response to extract the image data
      try {
        final responseData = jsonDecode(response.body);
        _log('API response structure: ${responseData.keys}');

        // Check if we have an inline data content
        if (responseData['candidates'] != null &&
            responseData['candidates'][0]['content']['parts'] != null) {
          final parts = responseData['candidates'][0]['content']['parts'];
          _log('Found ${parts.length} parts in response');

          for (final part in parts) {
            if (part['inlineData'] != null) {
              _log('Found inline image data');
              // This is our image data
              final String base64Image = part['inlineData']['data'];
              _log('Image data size: ${base64Image.length} characters');
              return base64Image;
            }
          }

          _logError('No inline image data found in parts');
        }

        _logError('No image data found in the response');
        return null;
      } catch (e) {
        _logError('Error parsing response JSON', e);
        _logError('Raw response: ${response.body}');
        return null;
      }
    } catch (e) {
      _logError('Error generating content with base64 data', e);
      return null;
    }
  }

  /// Generates a mockup using base64 image data
  static Future<String> generateMockupFromBase64({
    required String referenceBase64,
    required String designBase64,
    required String referenceMimeType,
    required String designMimeType,
    double scale = 100,
    double horizontalOffset = 0,
    double verticalOffset = 0,
    double rotation = 0,
    String selectedColor = '#FFFFFF',
    String selectedPosition = 'center',
    String selectedEnvironment = 'plain',
  }) async {
    _log('Starting mockup generation from base64 data');
    _log(
      'Parameters: scale=$scale%, hOffset=$horizontalOffset%, vOffset=$verticalOffset%, rotation=$rotation°',
    );
    _log(
      'Base64 sizes: reference=${referenceBase64.length} chars, design=${designBase64.length} chars',
    );
    _log('MIME types: reference=$referenceMimeType, design=$designMimeType');
    _log('Customization: color=$selectedColor, position=$selectedPosition, environment=$selectedEnvironment');

    try {
      // Validate base64 data
      if (referenceBase64.isEmpty) {
        _logError('Reference base64 data is empty');
        throw Exception('Reference base64 data cannot be empty');
      }
      if (designBase64.isEmpty) {
        _logError('Design base64 data is empty');
        throw Exception('Design base64 data cannot be empty');
      }

      // Generate mockup using base64 data directly
      _log('Generating mockup with inline base64 data...');
      final result = await _generateWithBase64(
        referenceBase64,
        designBase64,
        referenceMimeType,
        designMimeType,
        scale,
        horizontalOffset,
        verticalOffset,
        rotation,
        selectedColor,
        selectedPosition,
        selectedEnvironment,
      );

      if (result == null) {
        throw Exception('Failed to generate mockup');
      }

      _log('Mockup generation from base64 completed successfully');
      return result;
    } catch (e) {
      _logError('Mockup generation from base64 failed', e);

      if (e.toString().contains('API_KEY')) {
        _logError('API key validation failed');
        throw Exception(
          'Invalid API key. Please check your Gemini API key configuration.',
        );
      } else if (e.toString().contains('quota')) {
        _logError('API quota exceeded');
        throw Exception('API quota exceeded. Please try again later.');
      } else if (e.toString().contains('rate limit')) {
        _logError('API rate limit exceeded');
        throw Exception(
          'API rate limit exceeded. Please try again in a few moments.',
        );
      }
      _logError('Unknown error during mockup generation from base64', e);
      throw Exception('Failed to generate mockup: $e');
    }
  }

  /// Creates the prompt text based on the cURL example
  static String createPrompt({
    required double scale,
    required double horizontalOffset,
    required double verticalOffset,
    required double rotation,
    required String selectedColor,
    required String selectedPosition,
    required String selectedEnvironment,
  }) {
    String positionInstruction = '';
    
    // Generate position-specific instructions
    switch (selectedPosition) {
      case 'center':
        positionInstruction = 'Place the design in the center of the product, perfectly centered and balanced.';
        break;
      case 'top_right_pocket':
        positionInstruction = 'Place the design on the upper right chest area, positioned as if on a pocket. Make it look natural and properly sized for a pocket placement.';
        break;
      case 'left_sleeve':
        positionInstruction = 'Place the design on the left sleeve area, positioned for sleeve printing. Consider the sleeve curvature and make it look natural.';
        break;
      case 'right_sleeve':
        positionInstruction = 'Place the design on the right sleeve area, positioned for sleeve printing. Consider the sleeve curvature and make it look natural.';
        break;
      case 'all_over':
        positionInstruction = 'Create an all-over print pattern by repeating the design across the entire product surface. Ensure seamless tiling and natural coverage.';
        break;
      case 'center_front':
        positionInstruction = 'Place the design in the center front area of the product, prominently displayed and centered.';
        break;
      case 'wrap_around':
        positionInstruction = 'Create a wrap-around effect by placing the design so it extends around the sides of the product, considering the 3D curvature.';
        break;
      case 'handle_area':
        positionInstruction = 'Position the design near the handle area of the product, ensuring proper placement and visibility while avoiding interference with the handle.';
        break;
      case 'top_panel':
        positionInstruction = 'Place the design on the top panel or upper surface of the product, ensuring proper perspective and visibility.';
        break;
      case 'side_panel':
        positionInstruction = 'Place the design on the side panel of the product, considering the side perspective and surface curvature.';
        break;
      case 'grip_area':
        positionInstruction = 'Position the design on the grip area of the product, ensuring it remains visible and functional while maintaining ergonomic considerations.';
        break;
      case 'back_panel':
        positionInstruction = 'Place the design on the back panel of the product, ensuring proper alignment and visibility from the back.';
        break;
      case 'corner':
        positionInstruction = 'Position the design in a corner area of the product, creating an aesthetically pleasing offset placement.';
        break;
      case 'center_side':
        positionInstruction = 'Place the design on the center side area of the footwear, ensuring proper visibility and alignment.';
        break;
      case 'toe_area':
        positionInstruction = 'Position the design on the toe area of the footwear, considering the shape and curvature of the toe region.';
        break;
      case 'heel_area':
        positionInstruction = 'Place the design on the heel area of the footwear, ensuring proper placement and visibility.';
        break;
      case 'center_back':
        positionInstruction = 'Position the design on the center back area of the pet product, ensuring proper alignment and visibility.';
        break;
      case 'chest_area':
        positionInstruction = 'Place the design on the chest area of the pet product, ensuring comfortable and visible placement.';
        break;
      default:
        positionInstruction = 'Place the design in a natural, centered position on the product.';
    }

    // Generate environment-specific instructions
    String environmentInstruction = '';
    if (selectedEnvironment != 'plain') {
      switch (selectedEnvironment) {
        case 'casual_street':
          environmentInstruction = 'The final image should have a casual street environment background with urban elements like buildings, sidewalks, and street atmosphere.';
          break;
        case 'urban_setting':
          environmentInstruction = 'Create an urban setting with city elements, modern architecture, and metropolitan atmosphere in the background.';
          break;
        case 'park_outdoor':
          environmentInstruction = 'Place the product in a park or outdoor setting with natural elements like trees, grass, and outdoor lighting.';
          break;
        case 'urban_street':
          environmentInstruction = 'Set the scene on an urban street with city elements, pedestrians, and street-level perspective.';
          break;
        case 'casual_setting':
          environmentInstruction = 'Create a casual, everyday setting with relaxed atmosphere and typical indoor/outdoor casual environment.';
          break;
        case 'kitchen_table':
          environmentInstruction = 'Place the product on a kitchen table or countertop with kitchen elements, warm lighting, and homey atmosphere.';
          break;
        case 'cozy_home':
          environmentInstruction = 'Create a cozy home environment with comfortable indoor setting, warm lighting, and domestic atmosphere.';
          break;
        case 'modern_interior':
          environmentInstruction = 'Set the product in a modern interior with contemporary design, clean lines, and stylish home environment.';
          break;
        case 'gym_fitness':
          environmentInstruction = 'Place the product in a gym or fitness environment with exercise equipment, athletic atmosphere, and motivational setting.';
          break;
        case 'outdoor_sports':
          environmentInstruction = 'Create an outdoor sports environment with athletic fields, courts, or natural sports settings.';
          break;
        case 'sports_field':
          environmentInstruction = 'Set the scene on a sports field or court with appropriate sporting environment and athletic atmosphere.';
          break;
        case 'office_desk':
          environmentInstruction = 'Place the product on an office desk with work elements, professional setting, and business environment.';
          break;
        case 'modern_workspace':
          environmentInstruction = 'Create a modern workspace with contemporary office elements, technology, and professional atmosphere.';
          break;
        case 'tech_environment':
          environmentInstruction = 'Set the product in a technology-focused environment with gadgets, modern electronics, and innovative atmosphere.';
          break;
        case 'street_style':
          environmentInstruction = 'Create a street style environment with urban fashion elements, modern street culture, and trendy atmosphere.';
          break;
        case 'urban_walkway':
          environmentInstruction = 'Place the product on an urban walkway or path with city elements, pedestrian traffic, and metropolitan feel.';
          break;
        case 'home_interior':
          environmentInstruction = 'Set the product in a home interior with comfortable domestic setting, furniture, and residential atmosphere.';
          break;
        case 'garden_park':
          environmentInstruction = 'Create a garden or park environment with natural elements, greenery, and outdoor recreational setting.';
          break;
        case 'pet_play_area':
          environmentInstruction = 'Place the product in a pet play area with pet-friendly elements, toys, and comfortable animal environment.';
          break;
        default:
          environmentInstruction = '';
      }
    }

    return """You are an expert at creating photorealistic product mockups. Your goal is to seamlessly integrate a 'design image' onto a product within a 'reference image'. The final result must look indistinguishable from a real photograph.

Product Color: The base product color is $selectedColor. Ensure the design integrates naturally with this color background.

Design Position: $positionInstruction

${environmentInstruction.isNotEmpty ? 'Environment Setting: $environmentInstruction' : ''}

Key Instructions for all modes:
1.  **Lighting and Shadows:** Do NOT add new, dramatic, or artificial lighting. The lighting on the applied design MUST perfectly match the ambient lighting, shadows, and highlights already present in the reference image. The design should look naturally part of the original photo.
2.  **Texture and Material:** The design must adopt the texture and material properties of the product's surface. For example, on fabric it should follow folds and wrinkles; on a glossy ceramic mug it must have appropriate reflections; on brushed metal it should match the sheen.
3.  **Perspective and Wrap:** The design must be warped and angled to perfectly match the perspective and curvature of the product in the reference image.
4.  **Clarity and Quality:** All text and details from the design image must remain sharp, clear, and free of any spelling errors or artifacts. The final output must be a high-quality image.

Application Mode: Logo/Decal
-   Place the design image as a single element onto the product according to the position instructions above.
-   Do NOT repeat or tile the design image unless specified by the position (like all-over print).
-   **Transform Instructions:**
    -   **Scale:** Adjust the design's size to be ${scale.toInt()}% of its default placement size.
    -   **Horizontal Offset:** Shift the design horizontally by ${horizontalOffset.toInt()}% of the product's width (a positive value shifts right, negative shifts left).
    -   **Vertical Offset:** Shift the design vertically by ${verticalOffset.toInt()}% of the product's height (a positive value shifts down, negative shifts up).
    -   **Rotation:** Rotate the design by ${rotation.toInt()} degrees clockwise.""";
  }

  /// Gets MIME type based on file extension
  static String getMimeType(String filePath) {
    final extension = filePath.toLowerCase().split('.').last;
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg'; // Default to JPEG
    }
  }

  /// Validates API key configuration
  static bool isApiKeyConfigured() {
    return _apiKey != 'YOUR_API_KEY' && _apiKey.isNotEmpty;
  }

  /// Gets the configured API key (for validation purposes)
  static String getApiKey() {
    return _apiKey;
  }
}
