import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/news_article.dart';

class CachedNewsBundle {
  const CachedNewsBundle({
    required this.query,
    required this.articleLimit,
    required this.articles,
  });

  final String query;
  final int articleLimit;
  final List<NewsArticle> articles;
}

class NewsCache {
  NewsCache(this._preferences);

  static const String _articlesKey = 'cached_news_articles';
  static const String _queryKey = 'cached_news_query';
  static const String _limitKey = 'cached_news_limit';
  static const String _darkModeKey = 'cached_dark_mode';
  static const String _apiKeyKey = 'cached_gnews_api_key';

  final SharedPreferences _preferences;

  CachedNewsBundle? load() {
    final rawArticles = _preferences.getString(_articlesKey);
    if (rawArticles == null || rawArticles.isEmpty) {
      return null;
    }

    final decodedArticles = jsonDecode(rawArticles) as List<dynamic>;
    return CachedNewsBundle(
      query: _preferences.getString(_queryKey) ?? 'latest',
      articleLimit: _preferences.getInt(_limitKey) ?? 10,
      articles: decodedArticles
          .whereType<Map<String, dynamic>>()
          .map(NewsArticle.fromCachedJson)
          .toList(growable: false),
    );
  }

  bool isDarkModeEnabled() {
    return _preferences.getBool(_darkModeKey) ?? false;
  }

  String? loadApiKey() {
    final apiKey = _preferences.getString(_apiKeyKey);
    if (apiKey == null || apiKey.trim().isEmpty) {
      return null;
    }

    return apiKey.trim();
  }

  Future<void> saveArticles({
    required String query,
    required int articleLimit,
    required List<NewsArticle> articles,
  }) async {
    final encodedArticles = jsonEncode(
      articles.map((article) => article.toJson()).toList(growable: false),
    );

    await _preferences.setString(_articlesKey, encodedArticles);
    await _preferences.setString(_queryKey, query);
    await _preferences.setInt(_limitKey, articleLimit);
  }

  Future<void> saveDarkMode(bool enabled) async {
    await _preferences.setBool(_darkModeKey, enabled);
  }

  Future<void> saveApiKey(String apiKey) async {
    await _preferences.setString(_apiKeyKey, apiKey.trim());
  }
}
