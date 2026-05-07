import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/news_article.dart';

class NewsServiceException implements Exception {
  NewsServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NewsService {
  NewsService({http.Client? client, String? apiKey})
    : _client = client ?? http.Client(),
      _apiKey =
          apiKey ??
          const String.fromEnvironment('GNEWS_API_KEY', defaultValue: '');

  final http.Client _client;
  String _apiKey;

  void setApiKey(String apiKey) {
    _apiKey = apiKey.trim();
  }

  bool get hasApiKey => _apiKey.trim().isNotEmpty && _apiKey != 'YOUR_API_KEY';

  Future<List<NewsArticle>> fetchArticles({
    required String query,
    required int articleLimit,
  }) async {
    if (!hasApiKey) {
      throw NewsServiceException(
        'Missing GNews API key. Run the app with --dart-define=GNEWS_API_KEY=your_key',
      );
    }

    final normalizedQuery = query.trim().isEmpty ? 'latest' : query.trim();
    final uri = Uri.https('gnews.io', '/api/v4/search', <String, String>{
      'q': normalizedQuery,
      'token': _apiKey,
      'lang': 'en',
      'max': articleLimit.toString(),
      'sortby': 'publishedAt',
    });

    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != HttpStatus.ok) {
        throw NewsServiceException(
          'Failed to load news. Server responded with ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw NewsServiceException(
          'Unexpected response format from the news API.',
        );
      }

      final rawArticles = decoded['articles'];
      if (rawArticles is! List) {
        return <NewsArticle>[];
      }

      return rawArticles
          .whereType<Map<String, dynamic>>()
          .map(NewsArticle.fromJson)
          .where(
            (article) => article.title.isNotEmpty && article.url.isNotEmpty,
          )
          .toList(growable: false);
    } on SocketException {
      throw NewsServiceException(
        'No internet connection. Please check your network and try again.',
      );
    } on TimeoutException {
      throw NewsServiceException('The request timed out. Please try again.');
    } on FormatException {
      throw NewsServiceException('Received malformed data from GNews.');
    }
  }
}
