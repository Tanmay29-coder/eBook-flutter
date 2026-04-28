import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pocket Library',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        scaffoldBackgroundColor: const Color(0xFFFDFDFD),
        useMaterial3: true,
      ),
      home: const LibraryScreen(),
    );
  }
}

class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.category,
    required this.downloadUrl,
    required this.assetPath,
    required this.accentColor,
  });

  final String id;
  final String title;
  final String author;
  final String description;
  final String category;
  final String downloadUrl;
  final String assetPath;
  final Color accentColor;
}

const List<Book> kBookCatalog = [
  Book(
    id: 'sherlock-holmes',
    title: 'The Adventures of Sherlock Holmes',
    author: 'Arthur Conan Doyle',
    description: 'A classic collection of detective mysteries.',
    category: 'Mystery',
    downloadUrl: 'https://www.gutenberg.org/cache/epub/1661/pg1661.txt',
    assetPath: 'assets/books/sherlock_holmes.txt',
    accentColor: Color(0xFF5B6CFF),
  ),
  Book(
    id: 'pride-and-prejudice',
    title: 'Pride and Prejudice',
    author: 'Jane Austen',
    description: 'A timeless novel about love, wit, and family.',
    category: 'Romance',
    downloadUrl: 'https://www.gutenberg.org/cache/epub/1342/pg1342.txt',
    assetPath: 'assets/books/pride_and_prejudice.txt',
    accentColor: Color(0xFFE26D9B),
  ),
  Book(
    id: 'dracula',
    title: 'Dracula',
    author: 'Bram Stoker',
    description: 'Letters and journals unravel a gothic horror story.',
    category: 'Horror',
    downloadUrl: 'https://www.gutenberg.org/cache/epub/345/pg345.txt',
    assetPath: 'assets/books/dracula.txt',
    accentColor: Color(0xFF7A3EFF),
  ),
  Book(
    id: 'frankenstein',
    title: 'Frankenstein',
    author: 'Mary Shelley',
    description: 'A scientist pushes ambition too far and creates a monster.',
    category: 'Sci-Fi',
    downloadUrl: 'https://www.gutenberg.org/cache/epub/84/pg84.txt',
    assetPath: 'assets/books/frankenstein.txt',
    accentColor: Color(0xFF1BA784),
  ),
  Book(
    id: 'little-women',
    title: 'Little Women',
    author: 'Louisa May Alcott',
    description: 'A warm coming-of-age story about the March sisters.',
    category: 'Family',
    downloadUrl: 'https://www.gutenberg.org/cache/epub/514/pg514.txt',
    assetPath: 'assets/books/little_women.txt',
    accentColor: Color(0xFFF2994A),
  ),
  Book(
    id: 'the-secret-garden',
    title: 'The Secret Garden',
    author: 'Frances Hodgson Burnett',
    description: 'A hidden garden helps heal loneliness and awaken wonder.',
    category: 'Classic',
    downloadUrl: 'https://www.gutenberg.org/cache/epub/17396/pg17396.txt',
    assetPath: 'assets/books/the_secret_garden.txt',
    accentColor: Color(0xFF2E9E6F),
  ),
];

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, bool> _downloaded = <String, bool>{};
  final Map<String, bool> _favorites = <String, bool>{};
  final Map<String, bool> _loading = <String, bool>{};
  final Map<String, int> _progress = <String, int>{};
  SharedPreferences? _prefs;
  String _selectedCategory = 'All';
  bool _showDownloadedOnly = false;
  bool _showFavoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {});
    });
    _loadLibraryState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLibraryState() async {
    _prefs ??= await SharedPreferences.getInstance();
    final Map<String, bool> nextDownloaded = <String, bool>{};
    final Map<String, bool> nextFavorites = <String, bool>{};
    final Map<String, int> nextProgress = <String, int>{};

    for (final Book book in kBookCatalog) {
      nextDownloaded[book.id] = (_prefs?.getString(_bookKey(book)) ?? '').isNotEmpty;
      nextFavorites[book.id] = _prefs?.getBool(_favoriteKey(book)) ?? false;
      final double savedProgress = _prefs?.getDouble(_progressKey(book)) ?? 0;
      nextProgress[book.id] = (savedProgress * 100).round();
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _downloaded
        ..clear()
        ..addAll(nextDownloaded);
      _favorites
        ..clear()
        ..addAll(nextFavorites);
      _progress
        ..clear()
        ..addAll(nextProgress);
    });
  }

  String _bookKey(Book book) => 'book_${book.id}';
  String _favoriteKey(Book book) => 'favorite_${book.id}';
  String _progressKey(Book book) => 'progress_${book.id}';

  List<String> get _categories {
    final Set<String> unique = <String>{'All', ...kBookCatalog.map((Book b) => b.category)};
    return unique.toList();
  }

  List<Book> get _visibleBooks {
    final String query = _searchController.text.trim().toLowerCase();

    return kBookCatalog.where((Book book) {
      final bool matchesQuery =
          query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.category.toLowerCase().contains(query);
      final bool matchesCategory =
          _selectedCategory == 'All' || book.category == _selectedCategory;
      final bool matchesDownloaded = !_showDownloadedOnly || (_downloaded[book.id] ?? false);
      final bool matchesFavorite = !_showFavoritesOnly || (_favorites[book.id] ?? false);
      return matchesQuery && matchesCategory && matchesDownloaded && matchesFavorite;
    }).toList();
  }

  int get _downloadedCount => _downloaded.values.where((bool value) => value).length;
  int get _favoriteCount => _favorites.values.where((bool value) => value).length;
  int get _inProgressCount =>
      _progress.values.where((int value) => value > 0 && value < 100).length;

  Future<void> _downloadBook(Book book) async {
    setState(() {
      _loading[book.id] = true;
      _progress[book.id] = 0;
    });

    try {
      _prefs ??= await SharedPreferences.getInstance();
      final String content = await _loadBookContent(book);
      await _prefs!.setString(_bookKey(book), content);

      if (!mounted) {
        return;
      }

      setState(() {
        _downloaded[book.id] = true;
        _progress[book.id] = _progress[book.id] ?? 0;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${book.title} added to your library')));
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not download ${book.title}')));
    } finally {
      if (!mounted) {
        return;
      }

      setState(() {
        _loading[book.id] = false;
      });
    }
  }

  Future<String> _loadBookContent(Book book) async {
    try {
      final http.Response response = await http.get(Uri.parse(book.downloadUrl));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        return utf8.decode(response.bodyBytes);
      }
    } catch (_) {
      // Fall back to bundled book text when the browser blocks cross-origin fetches.
    }

    return rootBundle.loadString(book.assetPath);
  }

  Future<void> _removeDownload(Book book) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.remove(_bookKey(book));
    await _prefs!.remove(_progressKey(book));

    if (!mounted) {
      return;
    }

    setState(() {
      _downloaded[book.id] = false;
      _progress[book.id] = 0;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${book.title} removed from downloads')));
  }

  Future<void> _toggleFavorite(Book book) async {
    _prefs ??= await SharedPreferences.getInstance();
    final bool nextValue = !(_favorites[book.id] ?? false);
    await _prefs!.setBool(_favoriteKey(book), nextValue);

    if (!mounted) {
      return;
    }

    setState(() {
      _favorites[book.id] = nextValue;
    });
  }

  Future<void> _openBook(Book book) async {
    _prefs ??= await SharedPreferences.getInstance();
    final String content = _prefs?.getString(_bookKey(book)) ?? '';

    if (content.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${book.title} is not downloaded yet')));
      return;
    }

    if (!mounted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(book: book, content: content),
      ),
    );
    await _loadLibraryState();
  }

  @override
  Widget build(BuildContext context) {
    final List<Book> visibleBooks = _visibleBooks;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _LibraryHeader(
              downloadedCount: _downloadedCount,
              favoriteCount: _favoriteCount,
              inProgressCount: _inProgressCount,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by title, author, or genre',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemBuilder: (BuildContext context, int index) {
                  final String category = _categories[index];
                  final bool selected = _selectedCategory == category;
                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                  );
                },
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemCount: _categories.length,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilterChip(
                  label: const Text('Downloaded only'),
                  selected: _showDownloadedOnly,
                  onSelected: (bool value) {
                    setState(() {
                      _showDownloadedOnly = value;
                    });
                  },
                ),
                FilterChip(
                  label: const Text('Favorites only'),
                  selected: _showFavoritesOnly,
                  onSelected: (bool value) {
                    setState(() {
                      _showFavoritesOnly = value;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Library',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${visibleBooks.length} books',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (visibleBooks.isEmpty)
              const _EmptyLibraryState()
            else
              for (final Book book in visibleBooks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _BookCard(
                    book: book,
                    isDownloaded: _downloaded[book.id] ?? false,
                    isFavorite: _favorites[book.id] ?? false,
                    isLoading: _loading[book.id] ?? false,
                    progress: _progress[book.id] ?? 0,
                    onDownload: () => _downloadBook(book),
                    onRead: () => _openBook(book),
                    onFavorite: () => _toggleFavorite(book),
                    onRemove: () => _removeDownload(book),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _LibraryHeader extends StatelessWidget {
  const _LibraryHeader({
    required this.downloadedCount,
    required this.favoriteCount,
    required this.inProgressCount,
  });

  final int downloadedCount;
  final int favoriteCount;
  final int inProgressCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4454FF), Color(0xFF7B61FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pocket Library',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Discover classics, save favorites, and continue where you left off.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.92)),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _StatCard(label: 'Downloaded', value: '$downloadedCount'),
              ),
              const SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'Favorites', value: '$favoriteCount')),
              const SizedBox(width: 10),
              Expanded(child: _StatCard(label: 'Reading', value: '$inProgressCount')),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
          ),
        ],
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.isDownloaded,
    required this.isFavorite,
    required this.isLoading,
    required this.progress,
    required this.onDownload,
    required this.onRead,
    required this.onFavorite,
    required this.onRemove,
  });

  final Book book;
  final bool isDownloaded;
  final bool isFavorite;
  final bool isLoading;
  final int progress;
  final VoidCallback onDownload;
  final VoidCallback onRead;
  final VoidCallback onFavorite;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x11000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 62,
                height: 84,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      book.accentColor,
                      book.accentColor.withValues(alpha: 0.7),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            book.title,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: onFavorite,
                          icon: Icon(
                            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            color: isFavorite ? Colors.redAccent : Colors.black45,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.author,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Tag(text: book.category, color: book.accentColor),
                        if (isDownloaded) const _NeutralTag(text: 'Saved'),
                        if (progress > 0) _NeutralTag(text: '$progress% read'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            book.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 16),
          if (progress > 0 && progress < 100) ...[
            LinearProgressIndicator(value: progress / 100),
            const SizedBox(height: 8),
          ],
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: isLoading || isDownloaded ? null : onDownload,
                icon: isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(isDownloaded ? Icons.check_circle_rounded : Icons.download_rounded),
                label: Text(isDownloaded ? 'Saved' : 'Download'),
              ),
              OutlinedButton.icon(
                onPressed: isDownloaded ? onRead : null,
                icon: Icon(progress > 0 ? Icons.play_arrow_rounded : Icons.chrome_reader_mode_rounded),
                label: Text(progress > 0 ? 'Continue' : 'Read'),
              ),
              if (isDownloaded)
                TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Remove'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _NeutralTag extends StatelessWidget {
  const _NeutralTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F6),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(text),
    );
  }
}

class _EmptyLibraryState extends StatelessWidget {
  const _EmptyLibraryState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 42, color: Colors.black45),
          const SizedBox(height: 12),
          Text(
            'No books matched your filters.',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Try another search, category, or turn off your filters.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.book,
    required this.content,
  });

  final Book book;
  final String content;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  SharedPreferences? _prefs;
  double _fontSize = 18;
  bool _darkMode = false;
  bool _restoredScroll = false;

  String get _progressKey => 'progress_${widget.book.id}';
  String get _fontKey => 'font_${widget.book.id}';
  String get _themeKey => 'dark_${widget.book.id}';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_saveReaderProgress);
    _loadReaderSettings();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_saveReaderProgress)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadReaderSettings() async {
    _prefs ??= await SharedPreferences.getInstance();
    final double savedProgress = _prefs?.getDouble(_progressKey) ?? 0;
    final double savedFontSize = _prefs?.getDouble(_fontKey) ?? 18;
    final bool savedDarkMode = _prefs?.getBool(_themeKey) ?? false;

    if (!mounted) {
      return;
    }

    setState(() {
      _fontSize = savedFontSize;
      _darkMode = savedDarkMode;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients || _restoredScroll) {
        return;
      }
      final double maxExtent = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(maxExtent * savedProgress.clamp(0, 1));
      _restoredScroll = true;
    });
  }

  Future<void> _saveReaderProgress() async {
    if (!_scrollController.hasClients) {
      return;
    }

    _prefs ??= await SharedPreferences.getInstance();
    final double maxExtent = _scrollController.position.maxScrollExtent;
    final double progress = maxExtent <= 0 ? 0 : (_scrollController.offset / maxExtent).clamp(0, 1);
    await _prefs!.setDouble(_progressKey, progress);
  }

  Future<void> _updateFontSize(double value) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setDouble(_fontKey, value);
    setState(() {
      _fontSize = value;
    });
  }

  Future<void> _toggleDarkMode(bool value) async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(_themeKey, value);
    setState(() {
      _darkMode = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color background = _darkMode ? const Color(0xFF16181D) : const Color(0xFFFFFCF5);
    final Color cardColor = _darkMode ? const Color(0xFF21242C) : Colors.white;
    final Color textColor = _darkMode ? Colors.white : const Color(0xFF1C2230);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: textColor,
        title: Text(widget.book.title),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.book.author,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: textColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Icon(Icons.dark_mode_outlined, color: textColor, size: 18),
                            Switch(value: _darkMode, onChanged: _toggleDarkMode),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(Icons.text_fields_rounded, color: textColor, size: 18),
                        Expanded(
                          child: Slider(
                            value: _fontSize,
                            min: 14,
                            max: 28,
                            divisions: 7,
                            label: _fontSize.round().toString(),
                            onChanged: _updateFontSize,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: SelectableText(
                      widget.content,
                      style: TextStyle(
                        height: 1.8,
                        fontSize: _fontSize,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
