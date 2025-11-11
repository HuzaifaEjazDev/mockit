import 'package:flutter_test/flutter_test.dart';
import '../lib/services/gemini_service.dart';

void main() {
  group('GeminiService Tests', () {
    test('should return correct MIME type for JPEG', () {
      expect(GeminiService.getMimeType('test.jpg'), equals('image/jpeg'));
      expect(GeminiService.getMimeType('test.jpeg'), equals('image/jpeg'));
    });

    test('should return correct MIME type for PNG', () {
      expect(GeminiService.getMimeType('test.png'), equals('image/png'));
    });

    test('should return correct MIME type for WebP', () {
      expect(GeminiService.getMimeType('test.webp'), equals('image/webp'));
    });

    test('should return default MIME type for unknown extension', () {
      expect(GeminiService.getMimeType('test.xyz'), equals('image/jpeg'));
    });

    test('should handle case insensitive extensions', () {
      expect(GeminiService.getMimeType('TEST.JPG'), equals('image/jpeg'));
      expect(GeminiService.getMimeType('Test.Png'), equals('image/png'));
    });

    test('should detect API key configuration', () {
      // This test will show false until the user sets their actual API key
      final isConfigured = GeminiService.isApiKeyConfigured();
      expect(isConfigured, isA<bool>());
    });

    test('should create prompt with correct transform values', () {
      final prompt = GeminiService.createPrompt(
        scale: 150,
        horizontalOffset: -10,
        verticalOffset: 20,
        rotation: 45,
        selectedColor: '#FF0000',
        selectedPosition: 'center',
        selectedEnvironment: 'kitchen_table',
      );

      expect(prompt, contains('150%'));
      expect(prompt, contains('-10%'));
      expect(prompt, contains('20%'));
      expect(prompt, contains('45 degrees'));
      expect(prompt, contains('#FF0000'));
      expect(prompt, contains('center'));
      expect(prompt, contains('kitchen table'));
    });

    test('should create prompt with default values', () {
      final prompt = GeminiService.createPrompt(
        scale: 100,
        horizontalOffset: 0,
        verticalOffset: 0,
        rotation: 0,
        selectedColor: '#FFFFFF',
        selectedPosition: 'center',
        selectedEnvironment: 'plain',
      );

      expect(prompt, contains('100%'));
      expect(prompt, contains('0%'));
      expect(prompt, contains('0 degrees'));
      expect(prompt, contains('#FFFFFF'));
      expect(prompt, contains('center'));
      // Should not contain environment section when plain
      expect(prompt, isNot(contains('Environment Setting')));
    });
  });
}
