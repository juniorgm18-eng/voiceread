import 'package:flutter/material.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;
import 'config/app_config.dart';
import 'models/book.dart';
import 'services/tts_service.dart';
import 'services/translation_service.dart';
import 'services/supabase_service.dart';
import 'pages/dashboard_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.printConfig();
  runApp(const VoiceReadApp());
}

class VoiceReadApp extends StatelessWidget {
  const VoiceReadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final TtsService _tts = TtsService();
  final TranslationService _translator = TranslationService();
  final SupabaseService _supabase = SupabaseService();
  List<Book> _books = [];
  bool _syncEnabled = false;
  String? _userId;
  int _selectedBookIndex = -1;
  bool _isPlaying = false;
  bool _isPaused = false;
  bool _isLoading = false;
  bool _isDarkMode = false;
  double _speechRate = 0.7;
  String _currentLanguage = 'pt-BR';
  double _currentPosition = 0;
  int _currentPage = 0;
  int _pausePageIndex = 0; // Página onde deu pause
  int _pauseWordIndex = 0;
  int _currentWordIndex = 0;
  double _fontSize = 22;
  Set<int> _favoritePages = {};
  String _searchQuery = '';
  bool _showSearch = false;
  int _sleepTimerMinutes = 0;
  DateTime? _sleepTimerEnd;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final ScrollController _textScrollController = ScrollController();
  String _currentCleanPageText = '';
  bool _isTranslating = false;
  bool _autoTranslate = false;
  bool _showDashboard = false;
  int _totalBooksAdded = 0;
  int _booksFinished = 0;
  int _totalPagesRead = 0;
  int _totalReadingMinutes = 0;
  DateTime? _readingStartTime;
  List<Book> _recentBooks = [];
  Map<int, Map<int, String>> _bookmarks = {};
  int _selectedThemeIndex = 0;
  final List<Color> _themes = [Colors.deepPurple, Colors.blue, Colors.green, Colors.orange, Colors.red, Colors.teal];
  bool _carMode = false;
  TextEditingController _urlController = TextEditingController();

  Book? get currentBook => _selectedBookIndex >= 0 && _selectedBookIndex < _books.length 
      ? _books[_selectedBookIndex] : null;

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadSettings();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('fontSize', _fontSize);
      await prefs.setDouble('speechRate', _speechRate);
      await prefs.setBool('isDarkMode', _isDarkMode);
      await prefs.setString('language', _currentLanguage);
      await prefs.setString('favoritePages', _favoritePages.join(','));
      
      await prefs.setInt('bookCount', _books.length);
      for (int i = 0; i < _books.length; i++) {
        await prefs.setString('bookName_$i', _books[i].name);
        await prefs.setString('bookText_$i', _books[i].text);
        await prefs.setString('bookPages_$i', _books[i].pages.join('|||PAGE|||'));
      }
      
      if (_selectedBookIndex >= 0 && _selectedBookIndex < _books.length) {
        await prefs.setInt('lastPage_$_selectedBookIndex', _currentPage);
        await prefs.setInt('selectedBookIndex', _selectedBookIndex);
      }
      
      await prefs.setInt('totalBooksAdded', _totalBooksAdded);
      await prefs.setInt('booksFinished', _booksFinished);
      await prefs.setInt('totalPagesRead', _totalPagesRead);
      await prefs.setInt('totalReadingMinutes', _totalReadingMinutes);
    } catch (e) {
      debugPrint('Error saving settings: $e');
    }
  }
  
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _fontSize = prefs.getDouble('fontSize') ?? 22;
        _speechRate = prefs.getDouble('speechRate') ?? 0.7;
        _isDarkMode = prefs.getBool('isDarkMode') ?? false;
        _currentLanguage = prefs.getString('language') ?? 'pt-BR';
        
        String? savedFavorites = prefs.getString('favoritePages');
        if (savedFavorites != null && savedFavorites.isNotEmpty) {
          _favoritePages = savedFavorites.split(',').map((e) => int.tryParse(e) ?? 0).toSet();
        }
        
        int bookCount = prefs.getInt('bookCount') ?? 0;
        for (int i = 0; i < bookCount; i++) {
          String? name = prefs.getString('bookName_$i');
          String? text = prefs.getString('bookText_$i');
          String? pagesStr = prefs.getString('bookPages_$i');
          if (name != null && text != null && pagesStr != null) {
            List<String> pages = pagesStr.split('|||PAGE|||');
            _books.add(Book(name: name, text: text, pages: pages));
          }
        }
        
        if (_books.isNotEmpty) {
          _selectedBookIndex = prefs.getInt('selectedBookIndex') ?? 0;
          if (_selectedBookIndex >= _books.length) {
            _selectedBookIndex = 0;
          }
        }
        
        _totalBooksAdded = prefs.getInt('totalBooksAdded') ?? 0;
        _booksFinished = prefs.getInt('booksFinished') ?? 0;
        _totalPagesRead = prefs.getInt('totalPagesRead') ?? 0;
        _totalReadingMinutes = prefs.getInt('totalReadingMinutes') ?? 0;
      });
      
      if (_selectedBookIndex >= 0 && _selectedBookIndex < _books.length) {
        int savedPage = prefs.getInt('lastPage_$_selectedBookIndex') ?? 0;
        setState(() {
          _currentPage = savedPage;
        });
      }
      
      debugPrint('Settings loaded');
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }
  }

  Future<void> _initTts() async {
    await _tts.initialize();
    
    _tts.onComplete = () {
      if (_isPlaying && mounted && currentBook != null) {
        _nextPageWithoutStop();
      }
    };
    
    _tts.onProgress = (start, end) {
      if (_isPlaying && mounted && currentBook != null && _currentCleanPageText.isNotEmpty) {
        _pausePageIndex = _currentPage;
        int totalChars = _currentCleanPageText.length;
        if (totalChars > 0) {
          _pauseWordIndex = (start * 100 ~/ totalChars).clamp(0, 99);
        }
        
        List<String> words = _currentCleanPageText.split(RegExp(r'\s+'));
        if (words.isEmpty) return;
        
        int currentIndex = 0;
        int charCount = 0;
        for (int i = 0; i < words.length; i++) {
          charCount += words[i].length;
          if (charCount >= start) {
            currentIndex = i;
            break;
          }
          charCount += 1;
        }
        
        currentIndex = currentIndex.clamp(0, words.length - 1);
        
        double scrollPosition = currentIndex / words.length;
        
        if (_textScrollController.hasClients) {
          double maxScroll = _textScrollController.position.maxScrollExtent;
          _textScrollController.jumpTo(maxScroll * scrollPosition);
        }
        
        setState(() {
          _currentWordIndex = currentIndex;
        });
      }
    };
  }
  
  Future<void> _nextPageWithoutStop() async {
    if (currentBook == null) return;
    setState(() {
      _currentWordIndex = 0;
    });
    if (_textScrollController.hasClients) {
      _textScrollController.jumpTo(0);
    }
    if (_currentPage < currentBook!.pages.length - 1) {
      setState(() {
        _currentPage++;
        _currentPosition = _currentPage / currentBook!.pages.length;
        _totalPagesRead++;
      });
      await _tts.setLanguage(_currentLanguage);
      String textToRead = currentBook!.pages[_currentPage];
      String cleanedText = _tts.cleanText(textToRead);
      await _speak(cleanedText);
    } else {
      _stopReading();
    }
  }

  Widget _buildHighlightedText(String text, int currentWordIndex, Color textColor) {
    if (text.isEmpty) return const SizedBox.shrink();
    
    List<String> words = text.split(RegExp(r'\s+'));
    List<TextSpan> spans = [];
    
    for (int i = 0; i < words.length; i++) {
      bool isCurrentWord = _isPlaying && (i == currentWordIndex || 
        (currentWordIndex == 0 && i == 0));
      
      String wordLower = words[i].toLowerCase();
      bool isSearchMatch = _searchQuery.isNotEmpty && wordLower.contains(_searchQuery);
      
      Color bgColor;
      Color wordColor;
      FontWeight fontWeight;
      
      if (isCurrentWord) {
        bgColor = Colors.yellow;
        wordColor = Colors.red;
        fontWeight = FontWeight.bold;
      } else if (isSearchMatch) {
        bgColor = Colors.green.withValues(alpha: 0.3);
        wordColor = Colors.green.shade700;
        fontWeight = FontWeight.bold;
      } else {
        bgColor = Colors.transparent;
        wordColor = textColor;
        fontWeight = FontWeight.normal;
      }
      
      spans.add(
        TextSpan(
          text: i > 0 ? ' ' : '',
          style: TextStyle(
            fontSize: _fontSize,
            color: textColor,
          ),
        ),
      );
      spans.add(
        TextSpan(
          text: words[i],
          style: TextStyle(
            fontSize: _fontSize,
            color: wordColor,
            backgroundColor: bgColor,
            fontWeight: fontWeight,
          ),
        ),
      );
    }
    
    return RichText(
      text: TextSpan(children: spans),
    );
  }

  Future<void> _speak(String text) async {
    String cleanedText = _tts.cleanText(text);
    _currentCleanPageText = cleanedText;
    setState(() {
      _currentWordIndex = 0;
    });
    await _tts.speak(cleanedText);
  }

  // ignore: unused_element
  void _splitIntoPages(String text) {
    if (text.isEmpty) return;
    int wordsPerPage = 150;
    List<String> words = text.split(RegExp(r'\s+'));
    for (int i = 0; i < words.length; i += wordsPerPage) {
      int end = (i + wordsPerPage < words.length) ? i + wordsPerPage : words.length;
      words.sublist(i, end).join(' ');
    }
  }

  Future<void> _setSpeechRate(double rate) async {
    double newRate = rate.clamp(0.1, 1.0);
    setState(() => _speechRate = newRate);
    await _tts.setSpeechRate(newRate);
    await _saveSettings();
  }

  void _toggleDarkMode() {
    setState(() => _isDarkMode = !_isDarkMode);
  }
  
  void _toggleCarMode() {
    setState(() {
      _carMode = !_carMode;
      if (_carMode) {
        _fontSize = 28;
      }
    });
    _saveSettings();
  }
  
  void _cycleTheme() {
    setState(() {
      _selectedThemeIndex = (_selectedThemeIndex + 1) % _themes.length;
    });
    _saveSettings();
  }
  
  void _toggleSync() async {
    if (!_syncEnabled) {
      _userId = 'user_${DateTime.now().millisecondsSinceEpoch}';
      _supabase.configure(url: 'https://uhpuxgaeswdjduwpobyq.supabase.co', anonKey: 'sb_publishable_f32NG99ftD8UFjgLBFG9FA_93X1GtSz');
    }
    setState(() => _syncEnabled = !_syncEnabled);
    if (_syncEnabled) {
      await _syncToCloud();
    }
  }
  
  Future<void> _syncToCloud() async {
    if (!_syncEnabled || _userId == null) return;
    try {
      await _supabase.syncUserData(_userId!, {
        'books': _books.map((b) => {'name': b.name, 'text': b.text, 'pages': b.pages}).toList(),
        'currentPage': _currentPage,
        'selectedBookIndex': _selectedBookIndex,
        'fontSize': _fontSize,
        'speechRate': _speechRate,
        'isDarkMode': _isDarkMode,
        'totalBooksAdded': _totalBooksAdded,
        'booksFinished': _booksFinished,
        'totalPagesRead': _totalPagesRead,
        'totalReadingMinutes': _totalReadingMinutes,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sincronizado com sucesso!'), duration: Duration(seconds: 2)),
        );
      }
    } catch (e) {
      debugPrint('Sync error: $e');
    }
  }
  
  Future<void> _loadFromCloud() async {
    if (!_syncEnabled || _userId == null) return;
    try {
      final data = await _supabase.getUserData(_userId!);
      if (data != null && data['data'] != null) {
        setState(() {
          _fontSize = (data['data']['fontSize'] ?? 22).toDouble();
          _speechRate = (data['data']['speechRate'] ?? 0.7).toDouble();
          _isDarkMode = data['data']['isDarkMode'] ?? false;
          _totalBooksAdded = data['data']['totalBooksAdded'] ?? 0;
          _booksFinished = data['data']['booksFinished'] ?? 0;
          _totalPagesRead = data['data']['totalPagesRead'] ?? 0;
          _totalReadingMinutes = data['data']['totalReadingMinutes'] ?? 0;
        });
      }
    } catch (e) {
      debugPrint('Load from cloud error: $e');
    }
  }
  
  void _addBookmark() {
    if (currentBook == null) return;
    int pageIndex = _currentPage;
    setState(() {
      if (!_bookmarks.containsKey(_selectedBookIndex)) {
        _bookmarks[_selectedBookIndex] = {};
      }
      _bookmarks[_selectedBookIndex]![pageIndex] = currentBook!.pages[pageIndex];
    });
    _saveSettings();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Marcador adicionado!'), duration: Duration(seconds: 1)),
    );
  }
  
  void _shareText() {
    if (currentBook == null) return;
    String text = currentBook!.pages[_currentPage];
    Share.share(text, subject: currentBook!.name);
  }
  
  Future<void> _loadFromUrl() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Carregar URL'),
        content: TextField(
          controller: _urlController,
          decoration: const InputDecoration(
            hintText: 'Cole a URL aqui...',
            prefixIcon: Icon(Icons.link),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _fetchUrlContent(_urlController.text);
            },
            child: const Text('Carregar'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _fetchUrlContent(String url) async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        String text = response.body;
        List<String> pages = _splitPages(text);
        Book newBook = Book(
          name: 'URL Content',
          text: text,
          pages: pages,
        );
        setState(() {
          _books.add(newBook);
          _selectedBookIndex = _books.length - 1;
          _currentPage = 0;
          _currentPosition = 0;
          _isLoading = false;
          _totalBooksAdded++;
        });
        _saveSettings();
      }
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint('Error loading URL: $e');
    }
  }

  String _cleanTextForSplit(String text) {
    return text
        .replaceAll(RegExp(r'[""„]'), ' ')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .replaceAll(RegExp(r'[\p{Emoji}]', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<String> _splitPages(String text) {
    if (text.isEmpty) return [];
    
    text = _cleanTextForSplit(text);
    
    // Limpa e formata o texto
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    text = text.trim();
    
    // Separa parágrafos e títulos
    List<String> parts = text.split(RegExp(r'\n\n+'));
    
    List<String> pages = [];
    StringBuffer currentPage = StringBuffer();
    int wordCount = 0;
    
    for (String part in parts) {
      String cleaned = part.trim();
      if (cleaned.isEmpty) continue;
      
      // Detecta títulos (linhas curtas ou com formato de título)
      bool isTitle = cleaned.length < 100 && 
          !cleaned.contains('. ') &&
          (cleaned == cleaned.toUpperCase() || 
           cleaned.split(' ').length < 10);
      
      // Adiciona pontuação de pausa para títulos
      if (isTitle && currentPage.isNotEmpty) {
        currentPage.write('. ');
      }
      
      int partWordCount = cleaned.split(RegExp(r'\s+')).length;
      
      // Se a parte individual é muito grande, divide em chunks menores
      if (partWordCount > 150) {
        List<String> words = cleaned.split(RegExp(r'\s+'));
        StringBuffer chunk = StringBuffer();
        int chunkCount = 0;
        
        for (String word in words) {
          chunk.write(word);
          chunk.write(' ');
          chunkCount++;
          
          if (chunkCount >= 80) {
            if (currentPage.isNotEmpty) {
              currentPage.write(' ');
            }
            currentPage.write(chunk.toString());
            wordCount += chunkCount;
            
            if (wordCount >= 150) {
              pages.add(currentPage.toString().trim());
              currentPage = StringBuffer();
              wordCount = 0;
            }
            chunk = StringBuffer();
            chunkCount = 0;
          }
        }
        
        if (chunk.isNotEmpty) {
          if (currentPage.isNotEmpty) {
            currentPage.write(' ');
          }
          currentPage.write(chunk.toString());
          wordCount += chunkCount;
        }
      } else {
        if (currentPage.isNotEmpty) {
          currentPage.write(' ');
        }
        currentPage.write(cleaned);
        wordCount += partWordCount;
      }
      
      // Quando atinge ~150 palavras, cria nova página
      if (wordCount >= 150) {
        pages.add(currentPage.toString().trim());
        currentPage = StringBuffer();
        wordCount = 0;
      }
    }
    
    // Adiciona a última página se houver conteúdo
    if (currentPage.isNotEmpty) {
      pages.add(currentPage.toString().trim());
    }
    
    if (pages.isEmpty) {
      pages.add(text);
    }
    
    return pages;
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt'],
        allowMultiple: true,
      );

      if (result != null && result.files.isNotEmpty) {
        debugPrint('Arquivos selecionados: ${result.files.length}');
        
        for (var file in result.files) {
          debugPrint('Processando arquivo: ${file.name}');
          debugPrint('Tamanho: ${file.size} bytes');
          
          String? filePath = file.path;
          String fileName = file.name;
          String extractedText = '';
          
          setState(() => _isLoading = true);
          
          if (filePath != null) {
            debugPrint('Caminho do arquivo: $filePath');
            
            String lowerName = fileName.toLowerCase();
            if (lowerName.endsWith('.pdf')) {
              try {
                final file = File(filePath);
                final bytes = await file.readAsBytes();
                extractedText = await _extractTextFromPdfBytes(bytes);
              } catch (e) {
                debugPrint('Erro ao ler PDF: $e');
              }
            } else if (lowerName.endsWith('.txt')) {
              try {
                final file = File(filePath);
                extractedText = await file.readAsString();
              } catch (e) {
                debugPrint('Erro ao ler TXT: $e');
              }
            }
          } else if (file.bytes != null && file.bytes!.isNotEmpty) {
            debugPrint('Usando bytes direto');
            String lowerName = fileName.toLowerCase();
            if (lowerName.endsWith('.pdf')) {
              extractedText = await _extractTextFromPdfBytes(file.bytes!);
            } else if (lowerName.endsWith('.txt')) {
              extractedText = String.fromCharCodes(file.bytes!);
            }
          } else {
            debugPrint('Bytes são nulos!');
          }

          debugPrint('Texto extraído: ${extractedText.length} caracteres');
          
          if (extractedText.isNotEmpty) {
            List<String> pages = _splitPages(extractedText);
            debugPrint('Páginas divididas: ${pages.length}');
            Book newBook = Book(
              name: fileName,
              text: extractedText,
              pages: pages,
            );
            
            setState(() {
              _books.add(newBook);
              _selectedBookIndex = _books.length - 1;
              _currentPage = 0;
              _currentPosition = 0;
              _isLoading = false;
              _totalBooksAdded++;
            });
            _saveSettings();
          }
        }
      } else {
        debugPrint('Nenhum arquivo selecionado');
      }
    } catch (e) {
      debugPrint('Error picking file: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<String> _extractTextFromPdfBytes(List<int> bytes) async {
    try {
      PdfDocument document = PdfDocument(inputBytes: bytes);
      StringBuffer textBuffer = StringBuffer();
      for (int i = 0; i < document.pages.count; i++) {
        PdfTextExtractor extractor = PdfTextExtractor(document);
        String pageText = extractor.extractText(startPageIndex: i, endPageIndex: i);
        textBuffer.writeln(pageText);
      }
      document.dispose();
      return textBuffer.toString();
    } catch (e) {
      debugPrint('Error extracting PDF text: $e');
      return 'Erro ao extrair texto do PDF: $e';
    }
  }

  void _selectBook(int index) {
    if (_isPlaying || _isPaused) {
      _stopReading();
    }
    setState(() {
      _selectedBookIndex = index;
      _currentPage = 0;
      _currentPosition = 0;
    });
  }

  Future<void> _startReading() async {
    if (currentBook == null || currentBook!.pages.isEmpty) return;

    debugPrint('Starting reading from page $_currentPage');
    
    _readingStartTime = DateTime.now();
    
    setState(() {
      _isPlaying = true;
      _isPaused = false;
    });
    _pulseController.repeat(reverse: true);

    try {
      await _tts.setLanguage(_currentLanguage);
      debugPrint('Language set to: $_currentLanguage');
      
      await Future.delayed(const Duration(milliseconds: 100));
      
      String textToRead = currentBook!.pages[_currentPage];
      String cleanedText = _tts.cleanText(textToRead);
      debugPrint('Text length: ${cleanedText.length} chars');
      debugPrint('First 50 chars: ${cleanedText.substring(0, cleanedText.length > 50 ? 50 : cleanedText.length)}');
      
      await _speak(cleanedText);
    } catch (e) {
      debugPrint('Error during speak: $e');
    }
  }
  
  Future<void> _setLanguage(String lang) async {
    setState(() {
      _currentLanguage = lang;
    });
    await _tts.setLanguage(lang);
    _saveSettings();
    debugPrint('Language changed to: $lang');
  }
  
  Future<void> _translateBook() async {
    if (currentBook == null) return;
    if (_isTranslating) return;
    
    setState(() {
      _isTranslating = true;
    });
    
    try {
      String sourceLang = _currentLanguage == 'pt-BR' ? 'en' : 'pt';
      String targetLang = _currentLanguage == 'pt-BR' ? 'pt' : 'en';
      
      String translatedText = await _translator.translate(
        currentBook!.text,
        from: sourceLang,
        to: targetLang,
      );
      
      List<String> translatedPages = _splitPages(translatedText);
      
      setState(() {
        _books[_selectedBookIndex] = Book(
          name: currentBook!.name,
          text: translatedText,
          pages: translatedPages,
        );
        _currentPage = 0;
        _currentCleanPageText = '';
        _autoTranslate = true;
      });
      
      debugPrint('Livro traduzido com sucesso');
    } catch (e) {
      debugPrint('Erro ao traduzir: $e');
    } finally {
      setState(() {
        _isTranslating = false;
      });
    }
  }
  
  void _setSleepTimer(int minutes) {
    setState(() {
      _sleepTimerMinutes = minutes;
      _sleepTimerEnd = DateTime.now().add(Duration(minutes: minutes));
    });
    
    Future.delayed(Duration(minutes: minutes), () {
      if (mounted && (_isPlaying || _isPaused)) {
        _stopReading();
        setState(() {
          _sleepTimerMinutes = 0;
          _sleepTimerEnd = null;
        });
      }
    });
  }
  
  void _toggleFavorite(int pageIndex) {
    setState(() {
      if (_favoritePages.contains(pageIndex)) {
        _favoritePages.remove(pageIndex);
      } else {
        _favoritePages.add(pageIndex);
      }
    });
    _saveSettings();
  }

  Future<void> _resumeReading() async {
    if (_isPaused && currentBook != null) {
      setState(() {
        _isPaused = false;
        _isPlaying = true;
        _currentPage = _pausePageIndex;
      });
      
      _pulseController.repeat(reverse: true);
      
      try {
        await _tts.setLanguage(_currentLanguage);
        await Future.delayed(const Duration(milliseconds: 100));
        
        String fullText = currentBook!.pages[_currentPage];
        int totalLength = fullText.length;
        int charPosition = (_pauseWordIndex * totalLength ~/ 100);
        
        if (charPosition > 0 && charPosition < totalLength - 50) {
          String textToRead = fullText.substring(charPosition);
          String cleanedText = _tts.cleanText(textToRead);
          debugPrint('Resuming from char $charPosition of $totalLength');
          await _speak(cleanedText);
        } else {
          String cleanedText = _tts.cleanText(fullText);
          debugPrint('Resuming from start of page');
          await _speak(cleanedText);
        }
      } catch (e) {
        debugPrint('Error during resume: $e');
      }
    }
  }

  Future<void> _pauseReading() async {
    await _tts.stop();
    _pulseController.stop();
    
    setState(() {
      _isPlaying = false;
      _isPaused = true;
      _currentWordIndex = 0;
    });
    
    debugPrint('Paused at page $_pausePageIndex, position $_pauseWordIndex%');
  }

  Future<void> _stopReading() async {
    await _tts.stop();
    _pulseController.stop();
    _pulseController.reset();
    
    if (_readingStartTime != null) {
      int minutes = DateTime.now().difference(_readingStartTime!).inMinutes;
      if (minutes > 0) {
        _totalReadingMinutes += minutes;
      }
      _readingStartTime = null;
    }
    
    bool isLastPage = currentBook != null && _currentPage >= currentBook!.pages.length - 1;
    if (isLastPage) {
      _booksFinished++;
    }
    
    setState(() {
      _isPlaying = false;
      _isPaused = false;
      _currentPosition = 0;
      _pausePageIndex = 0;
      _pauseWordIndex = 0;
      _currentWordIndex = 0;
    });
    _saveSettings();
  }

  Future<void> _nextPage() async {
    if (currentBook == null) return;
    await _tts.stop();
    if (_currentPage < currentBook!.pages.length - 1) {
      setState(() {
        _currentPage++;
        _currentPosition = _currentPage / currentBook!.pages.length;
        _totalPagesRead++;
      });
    }
  }

  Future<void> _previousPage() async {
    if (currentBook == null) return;
    await _tts.stop();
    if (_currentPage > 0) {
      setState(() {
        _currentPage--;
        _currentPosition = _currentPage / currentBook!.pages.length;
      });
    }
  }

  Future<void> _goToPage(int page) async {
    if (currentBook == null) return;
    await _tts.stop();
    setState(() {
      _currentPage = page;
      _currentPosition = page / currentBook!.pages.length;
    });
  }

  void _removeBook(int index) {
    if (_isPlaying || _isPaused) _stopReading();
    setState(() {
      _books.removeAt(index);
      if (_selectedBookIndex >= _books.length) {
        _selectedBookIndex = _books.isEmpty ? -1 : _books.length - 1;
      }
      _currentPage = 0;
      _currentPosition = 0;
      _pausePageIndex = 0;
      _pauseWordIndex = 0;
    });
  }

  void _goToHome() {
    if (_isPlaying || _isPaused) _stopReading();
    setState(() {
      _selectedBookIndex = -1;
      _currentPage = 0;
      _currentPosition = 0;
      _pausePageIndex = 0;
      _pauseWordIndex = 0;
    });
  }

  void _showDeleteDialog(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover Livro'),
        content: Text('Remover "${_books[index].name}" da lista?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _removeBook(index);
            },
            child: const Text('Remover', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tts.stop();
    _tts.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: _isDarkMode 
          ? ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF121212))
          : ThemeData.light(),
      debugShowCheckedModeBanner: false,
      home: _showDashboard ? DashboardPage(
        totalBooks: _totalBooksAdded,
        booksFinished: _booksFinished,
        totalPagesRead: _totalPagesRead,
        totalMinutes: _totalReadingMinutes,
        isDarkMode: _isDarkMode,
        onClose: () => setState(() => _showDashboard = false),
      ) : Scaffold(
        appBar: AppBar(
          title: Text(AppConfig.appName, overflow: TextOverflow.visible),
          backgroundColor: _isDarkMode ? Colors.grey[900] : Theme.of(context).colorScheme.inversePrimary,
          actions: [
            IconButton(
              icon: Icon(_showSearch ? Icons.search_off : Icons.search),
              onPressed: () {
                setState(() {
                  _showSearch = !_showSearch;
                  if (!_showSearch) _searchQuery = '';
                });
              },
              tooltip: 'Buscar no texto',
            ),
            IconButton(
              icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode),
              onPressed: _toggleDarkMode,
              tooltip: 'Modo Escuro',
            ),
            IconButton(
              icon: const Icon(Icons.dashboard),
              onPressed: () => setState(() => _showDashboard = true),
              tooltip: 'Dashboard',
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('PT', style: TextStyle(fontSize: 12)),
                    selected: _currentLanguage == 'pt-BR',
                    selectedColor: Colors.blue,
                    onSelected: (selected) {
                      if (selected) _setLanguage('pt-BR');
                    },
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('EN', style: TextStyle(fontSize: 12)),
                    selected: _currentLanguage == 'en-US',
                    selectedColor: Colors.blue,
                    onSelected: (selected) {
                      if (selected) _setLanguage('en-US');
                    },
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: Icon(Icons.translate, color: _autoTranslate ? Colors.green : null),
                    onPressed: _isTranslating ? null : () => _translateBook(),
                    tooltip: _autoTranslate ? 'Tradução ATIVADA' : 'Traduzir',
                  ),
                  IconButton(
                    icon: const Icon(Icons.link),
                    onPressed: _loadFromUrl,
                    tooltip: 'Carregar URL',
                  ),
                  IconButton(
                    icon: const Icon(Icons.share),
                    onPressed: currentBook != null ? _shareText : null,
                    tooltip: 'Compartilhar',
                  ),
                  IconButton(
                    icon: const Icon(Icons.bookmark_add),
                    onPressed: currentBook != null ? _addBookmark : null,
                    tooltip: 'Marcador',
                  ),
                  IconButton(
                    icon: Icon(_carMode ? Icons.directions_car : Icons.directions_car_outlined, color: _carMode ? Colors.green : null),
                    onPressed: _toggleCarMode,
                    tooltip: 'Modo Carro',
                  ),
                  IconButton(
                    icon: Icon(Icons.palette, color: _themes[_selectedThemeIndex]),
                    onPressed: _cycleTheme,
                    tooltip: 'Trocar Tema',
                  ),
                  IconButton(
                    icon: Icon(Icons.cloud_sync, color: _syncEnabled ? Colors.green : null),
                    onPressed: _toggleSync,
                    tooltip: _syncEnabled ? 'Sincronizado' : 'Sincronizar',
                  ),
                ],
              ),
              if (_showSearch && currentBook != null) ...[
                const SizedBox(height: 8),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar no texto...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                ),
              ],
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _pickFile,
                icon: const Icon(Icons.add),
                label: const Text('Adicionar Livros'),
              ),
              const SizedBox(height: 12),
              if (_isLoading)
                const CircularProgressIndicator()
              else if (_isTranslating)
                const Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 8),
                    Text('Traduzindo...', style: TextStyle(fontSize: 12)),
                  ],
                )
              else if (_books.isNotEmpty) ...[
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.home, size: 20),
                      onPressed: _goToHome,
                      tooltip: 'Tela Inicial',
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _books.length,
                          itemBuilder: (context, index) {
                            final book = _books[index];
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onLongPress: () => _showDeleteDialog(index),
                                child: ActionChip(
                                  avatar: _selectedBookIndex == index 
                                      ? const Icon(Icons.check, size: 18) 
                                      : const Icon(Icons.book, size: 18),
                                  label: Text(
                                    book.name.length > 20 
                                        ? '${book.name.substring(0, 17)}...' 
                                        : book.name,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  backgroundColor: _selectedBookIndex == index 
                                      ? Colors.deepPurple.withValues(alpha: 0.2)
                                      : null,
                                  onPressed: () => _selectBook(index),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (currentBook != null) ...[
                  Expanded(
                    flex: 9,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.description, size: 18, color: Colors.deepPurple),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    currentBook!.name,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.blue,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Página ${_currentPage + 1}/${currentBook!.pages.length}',
                                    style: const TextStyle(color: Colors.white, fontSize: 11),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                if (_isPlaying)
                                  AnimatedBuilder(
                                    animation: _pulseAnimation,
                                    builder: (context, child) {
                                      return Transform.scale(
                                        scale: _pulseAnimation.value,
                                        child: const Icon(Icons.volume_up, color: Colors.green, size: 18),
                                      );
                                    },
                                  ),
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: Icon(
                                    _favoritePages.contains(_currentPage) 
                                        ? Icons.star 
                                        : Icons.star_border,
                                    color: _favoritePages.contains(_currentPage) 
                                        ? Colors.amber 
                                        : null,
                                    size: 18,
                                  ),
                                  onPressed: () => _toggleFavorite(_currentPage),
                                  tooltip: _favoritePages.contains(_currentPage) 
                                      ? 'Remover favorito' 
                                      : 'Marcar favorito',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: _isDarkMode ? Colors.grey[800] : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: SingleChildScrollView(
                                  controller: _textScrollController,
                                  child: _buildHighlightedText(
                                    _currentCleanPageText.isNotEmpty 
                                        ? _currentCleanPageText 
                                        : currentBook!.pages.isNotEmpty 
                                            ? _tts.cleanText(currentBook!.pages[_currentPage])
                                            : '',
                                    _currentWordIndex,
                                    _isDarkMode ? Colors.white : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.skip_previous),
                        onPressed: currentBook!.pages.isNotEmpty ? _previousPage : null,
                        tooltip: 'Página Anterior',
                        iconSize: 20,
                      ),
                      if (_isPlaying || _isPaused)
                        IconButton(
                          icon: const Icon(Icons.pause),
                          onPressed: _isPlaying ? _pauseReading : _resumeReading,
                          iconSize: 28,
                          color: Colors.orange,
                          tooltip: _isPlaying ? 'Pausar' : 'Continuar',
                        )
                      else
                        IconButton(
                          icon: const Icon(Icons.play_arrow),
                          onPressed: currentBook != null ? _startReading : null,
                          iconSize: 28,
                          color: Colors.green,
                          tooltip: 'Play',
                        ),
                      IconButton(
                        icon: const Icon(Icons.stop),
                        onPressed: (_isPlaying || _isPaused) ? _stopReading : null,
                        iconSize: 28,
                        color: Colors.red,
                        tooltip: 'Parar',
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next),
                        onPressed: currentBook!.pages.isNotEmpty ? _nextPage : null,
                        tooltip: 'Próxima Página',
                        iconSize: 20,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.speed, size: 14),
                      const SizedBox(width: 4),
                      Text('Velocidade:', style: TextStyle(fontSize: 10)),
                      Expanded(
                        child: Slider(
                          value: _speechRate,
                          min: 0.1,
                          max: 1.0,
                          divisions: 9,
                          label: _speechRate.toStringAsFixed(1),
                          onChanged: (value) => _setSpeechRate(value),
                        ),
                      ),
                      Text(_speechRate.toStringAsFixed(1), style: const TextStyle(fontSize: 10)),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.text_fields, size: 14),
                      const SizedBox(width: 4),
                      Text('Fonte:', style: TextStyle(fontSize: 10)),
                      Expanded(
                        child: Slider(
                          value: _fontSize,
                          min: 14,
                          max: 40,
                          divisions: 13,
                          label: _fontSize.toInt().toString(),
                          onChanged: (value) {
                            setState(() {
                              _fontSize = value;
                            });
                            _saveSettings();
                          },
                        ),
                      ),
                      Text(_fontSize.toInt().toString(), style: const TextStyle(fontSize: 10)),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.timer, size: 14),
                      const SizedBox(width: 4),
                      Text('Dormir:', style: TextStyle(fontSize: 10)),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Off', style: TextStyle(fontSize: 9)),
                        selected: _sleepTimerMinutes == 0,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _sleepTimerMinutes = 0;
                              _sleepTimerEnd = null;
                            });
                          }
                        },
                      ),
                      ChoiceChip(
                        label: const Text('5m', style: TextStyle(fontSize: 9)),
                        selected: _sleepTimerMinutes == 5,
                        onSelected: (selected) {
                          if (selected) _setSleepTimer(5);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('10m', style: TextStyle(fontSize: 9)),
                        selected: _sleepTimerMinutes == 10,
                        onSelected: (selected) {
                          if (selected) _setSleepTimer(10);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('15m', style: TextStyle(fontSize: 9)),
                        selected: _sleepTimerMinutes == 15,
                        onSelected: (selected) {
                          if (selected) _setSleepTimer(15);
                        },
                      ),
                      if (_sleepTimerEnd != null)
                        Text(
                          '(${_sleepTimerEnd!.difference(DateTime.now()).inMinutes}m)',
                          style: const TextStyle(fontSize: 9, color: Colors.orange),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ] else ...[
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.library_books, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'Nenhum livro adicionado',
                          style: TextStyle(color: Colors.grey[600], fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Clique em "Adicionar Livros" para começar',
                          style: TextStyle(color: Colors.grey[500], fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}