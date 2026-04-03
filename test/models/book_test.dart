import 'package:flutter_test/flutter_test.dart';
import 'package:voiceread/models/book.dart';

void main() {
  group('Book Model', () {
    test('should create book with name, text and pages', () {
      final book = Book(
        name: 'Test Book',
        text: 'Hello world test',
        pages: ['Hello world', 'test'],
      );
      
      expect(book.name, 'Test Book');
      expect(book.text, 'Hello world test');
      expect(book.pages.length, 2);
    });
  });
}
