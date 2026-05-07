import 'package:flutter/material.dart';

import '../models/news_article.dart';
import '../models/search_scope.dart';
import '../services/news_cache.dart';
import '../services/news_service.dart';

class NewsProvider extends ChangeNotifier {
  NewsProvider({required NewsService service, required NewsCache cache})
    : _service = service,
      _cache = cache {
    _darkModeEnabled = _cache.isDarkModeEnabled();

    final cachedApiKey = _cache.loadApiKey();
    if (cachedApiKey != null) {
      _apiKey = cachedApiKey;
      _service.setApiKey(cachedApiKey);
    }

    final cachedState = _cache.load();
    if (cachedState != null) {
      _articles = cachedState.articles;
      _keywordQuery = cachedState.query;
      _articleLimit = cachedState.articleLimit;
    }
  }

  final NewsService _service;
  final NewsCache _cache;

  List<NewsArticle> _articles = <NewsArticle>[];
  String _keywordQuery = 'latest';
  String _filterQuery = '';
  String _apiKey = '';
  SearchScope _searchScope = SearchScope.all;
  int _articleLimit = 10;
  bool _isLoading = false;
  bool _darkModeEnabled = false;
  String? _errorMessage;

  List<NewsArticle> get articles => List<NewsArticle>.unmodifiable(_articles);
  String get keywordQuery => _keywordQuery;
  String get filterQuery => _filterQuery;
  String get apiKey => _apiKey;
  SearchScope get searchScope => _searchScope;
  int get articleLimit => _articleLimit;
  bool get isLoading => _isLoading;
  bool get isDarkModeEnabled => _darkModeEnabled;
  String? get errorMessage => _errorMessage;

  ThemeMode get themeMode =>
      _darkModeEnabled ? ThemeMode.dark : ThemeMode.light;

  List<NewsArticle> get filteredArticles {
    return _articles
        .where((article) {
          final query = _filterQuery.trim();
          if (query.isEmpty) {
            return true;
          }

          switch (_searchScope) {
            case SearchScope.all:
              return article.matchesQuery(query);
            case SearchScope.title:
              return article.matchesQuery(query, searchTitle: true);
            case SearchScope.author:
              return article.matchesQuery(query, searchAuthor: true);
          }
        })
        .toList(growable: false);
  }

  Future<void> initialize() async {
    if (_articles.isEmpty) {
      await fetchArticles();
      return;
    }

    await fetchArticles(silent: true);
  }

  Future<void> fetchArticles({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    } else {
      _errorMessage = null;
      notifyListeners();
    }

    try {
      if (!_service.hasApiKey) {
        throw NewsServiceException(
          'Add your GNews API key below to fetch articles.',
        );
      }

      final fetchedArticles = await _service.fetchArticles(
        query: _keywordQuery,
        articleLimit: _articleLimit,
      );

      _articles = fetchedArticles;
      _errorMessage = fetchedArticles.isEmpty
          ? 'No articles found for “$_keywordQuery”.'
          : null;
      await _cache.saveArticles(
        query: _keywordQuery,
        articleLimit: _articleLimit,
        articles: _articles,
      );
    } on NewsServiceException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Something went wrong while fetching news.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await fetchArticles();
  }

  Future<void> searchByKeyword(String query) async {
    final normalizedQuery = query.trim().isEmpty ? 'latest' : query.trim();
    if (normalizedQuery == _keywordQuery && _articles.isNotEmpty) {
      return;
    }

    _keywordQuery = normalizedQuery;
    await fetchArticles();
  }

  Future<void> updateArticleLimit(int limit) async {
    final normalizedLimit = limit.clamp(1, 50).toInt();
    if (normalizedLimit == _articleLimit && _articles.isNotEmpty) {
      return;
    }

    _articleLimit = normalizedLimit;
    await fetchArticles();
  }

  void updateFilterQuery(String value) {
    _filterQuery = value;
    notifyListeners();
  }

  Future<void> updateApiKey(String apiKey) async {
    final normalizedApiKey = apiKey.trim();
    _apiKey = normalizedApiKey;
    _service.setApiKey(normalizedApiKey);
    await _cache.saveApiKey(normalizedApiKey);
    notifyListeners();

    if (normalizedApiKey.isNotEmpty) {
      await fetchArticles();
    }
  }

  void updateSearchScope(SearchScope scope) {
    if (_searchScope == scope) {
      return;
    }

    _searchScope = scope;
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    _darkModeEnabled = !_darkModeEnabled;
    await _cache.saveDarkMode(_darkModeEnabled);
    notifyListeners();
  }
}
