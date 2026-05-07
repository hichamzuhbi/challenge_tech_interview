class NewsArticle {
  const NewsArticle({
    required this.title,
    required this.description,
    required this.content,
    required this.url,
    required this.imageUrl,
    required this.author,
    required this.publishedAt,
    required this.sourceName,
    required this.sourceUrl,
  });

  final String title;
  final String description;
  final String content;
  final String url;
  final String imageUrl;
  final String author;
  final DateTime? publishedAt;
  final String sourceName;
  final String sourceUrl;

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    final source = json['source'];
    final sourceMap = source is Map<String, dynamic>
        ? source
        : <String, dynamic>{};

    return NewsArticle(
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      imageUrl: (json['image'] ?? '').toString(),
      author: (json['author'] ?? '').toString(),
      publishedAt: DateTime.tryParse((json['publishedAt'] ?? '').toString()),
      sourceName: (sourceMap['name'] ?? '').toString(),
      sourceUrl: (sourceMap['url'] ?? '').toString(),
    );
  }

  factory NewsArticle.fromCachedJson(Map<String, dynamic> json) {
    return NewsArticle(
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      author: (json['author'] ?? '').toString(),
      publishedAt: DateTime.tryParse((json['publishedAt'] ?? '').toString()),
      sourceName: (json['sourceName'] ?? '').toString(),
      sourceUrl: (json['sourceUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'title': title,
      'description': description,
      'content': content,
      'url': url,
      'imageUrl': imageUrl,
      'author': author,
      'publishedAt': publishedAt?.toIso8601String(),
      'sourceName': sourceName,
      'sourceUrl': sourceUrl,
    };
  }

  bool matchesQuery(
    String query, {
    bool searchTitle = false,
    bool searchAuthor = false,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return true;
    }

    final titleMatch = title.toLowerCase().contains(normalizedQuery);
    final authorMatch = author.toLowerCase().contains(normalizedQuery);
    final contentMatch =
        description.toLowerCase().contains(normalizedQuery) ||
        content.toLowerCase().contains(normalizedQuery) ||
        sourceName.toLowerCase().contains(normalizedQuery);

    if (searchTitle) {
      return titleMatch;
    }

    if (searchAuthor) {
      return authorMatch;
    }

    return titleMatch || authorMatch || contentMatch;
  }
}
