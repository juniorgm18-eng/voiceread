import 'package:flutter/foundation.dart';
import 'package:translator/translator.dart';

class TranslationService {
  final GoogleTranslator _translator = GoogleTranslator();
  
  bool _isTranslating = false;
  bool get isTranslating => _isTranslating;

  Future<String> translate(String text, {required String from, required String to}) async {
    if (text.isEmpty) return text;
    if (from == to) return text;
    
    _isTranslating = true;
    try {
      final translation = await _translator.translate(text, from: from, to: to);
      return translation.text;
    } catch (e) {
      debugPrint('Translation error: $e');
      return text;
    } finally {
      _isTranslating = false;
    }
  }

  Future<String> detectAndTranslate(String text, String targetLang) async {
    if (text.isEmpty) return text;
    
    String sourceLang = 'auto';
    
    if (targetLang == 'pt') {
      sourceLang = 'en';
    } else if (targetLang == 'en') {
      sourceLang = 'pt';
    }
    
    return translate(text, from: sourceLang, to: targetLang);
  }
}
