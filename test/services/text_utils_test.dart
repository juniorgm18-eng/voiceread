import 'package:flutter_test/flutter_test.dart';

String cleanText(String text) {
  return text
      .replaceAll(RegExp(r'[""„]'), ' ')
      .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
      .replaceAll(RegExp(r'[\p{Emoji}]', unicode: true), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

double clampSpeechRate(double rate) {
  return rate.clamp(0.1, 1.0);
}

void main() {
  group('Text Cleaning', () {
    test('should remove quotes', () {
      final result = cleanText('Hello "World"');
      expect(result, 'Hello World');
    });

    test('should remove curly quotes', () {
      final result = cleanText('Hello „World"');
      expect(result, 'Hello World');
    });

    test('should remove control characters', () {
      final result = cleanText('Hello\x00World');
      expect(result, 'HelloWorld');
    });

    test('should trim extra whitespace', () {
      final result = cleanText('  Hello   World  ');
      expect(result, 'Hello World');
    });

    test('should handle empty string', () {
      final result = cleanText('');
      expect(result, '');
    });

    test('should preserve normal text', () {
      final result = cleanText('Hello World');
      expect(result, 'Hello World');
    });
  });

  group('Speech Rate', () {
    test('should clamp speech rate between 0.1 and 1.0', () {
      expect(clampSpeechRate(0.05), 0.1);
      expect(clampSpeechRate(1.5), 1.0);
      expect(clampSpeechRate(0.5), 0.5);
    });
  });
}
