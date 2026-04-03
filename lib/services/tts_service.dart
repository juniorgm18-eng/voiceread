import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  
  String _currentLanguage = 'pt-BR';
  double _speechRate = 0.7;
  
  Function(int start, int end)? onProgress;
  Function()? onComplete;
  Function()? onStart;
  Function(String error)? onError;

  String get currentLanguage => _currentLanguage;
  double get speechRate => _speechRate;

  Future<void> initialize() async {
    debugPrint('Initializing TTS...');
    
    await _tts.setSpeechRate(_speechRate);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    await _tts.setQueueMode(1);
    
    var languages = await _tts.getLanguages;
    debugPrint('Available languages: $languages');
    
    var isLanguageAvailable = await _tts.isLanguageAvailable(_currentLanguage);
    debugPrint('$_currentLanguage available: $isLanguageAvailable');
    
    var voices = await _tts.getVoices;
    debugPrint('Available voices: $voices');
    
    await _tts.setLanguage(_currentLanguage);
    
    _tts.setStartHandler(() {
      debugPrint('TTS started');
      onStart?.call();
    });
    
    _tts.setCompletionHandler(() {
      debugPrint('TTS completed');
      onComplete?.call();
    });
    
    _tts.setCancelHandler(() {
      debugPrint('TTS cancelled');
    });
    
    _tts.setErrorHandler((msg) {
      debugPrint('TTS error: $msg');
      onError?.call(msg.toString());
    });
    
    _tts.setProgressHandler((text, start, end, word) {
      onProgress?.call(start, end);
    });
    
    debugPrint('TTS initialized');
  }

  String cleanText(String text) {
    return text
        .replaceAll(RegExp(r'[""„]'), ' ')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .replaceAll(RegExp(r'[\p{Emoji}]', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> setLanguage(String lang) async {
    _currentLanguage = lang;
    await _tts.setLanguage(lang);
    debugPrint('Language set to: $lang');
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.1, 1.0);
    await _tts.setSpeechRate(_speechRate);
  }

  Future<void> speak(String text) async {
    String cleanedText = cleanText(text);
    await _tts.speak(cleanedText);
  }

  Future<void> stop() async {
    await _tts.stop();
  }

  void dispose() {
    _tts.stop();
  }
}
