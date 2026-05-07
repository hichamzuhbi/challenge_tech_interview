import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/search_scope.dart';
import '../providers/news_provider.dart';
import '../widgets/article_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _keywordController = TextEditingController();
  final TextEditingController _filterController = TextEditingController();
  final TextEditingController _articleLimitController = TextEditingController();

  bool _controllersSeeded = false;

  @override
  void dispose() {
    _apiKeyController.dispose();
    _keywordController.dispose();
    _filterController.dispose();
    _articleLimitController.dispose();
    super.dispose();
  }

  void _seedControllers(NewsProvider provider) {
    if (_controllersSeeded) {
      return;
    }

    _apiKeyController.text = provider.apiKey;
    _keywordController.text = provider.keywordQuery;
    _filterController.text = provider.filterQuery;
    _articleLimitController.text = provider.articleLimit.toString();
    _controllersSeeded = true;
  }

  Future<void> _saveApiKey(NewsProvider provider) async {
    await provider.updateApiKey(_apiKeyController.text);
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('GNews API key saved locally.')),
    );
  }

  Future<void> _submitKeywordSearch(NewsProvider provider) async {
    await provider.searchByKeyword(_keywordController.text);
  }

  Future<void> _submitArticleLimit(NewsProvider provider) async {
    final parsedLimit = int.tryParse(_articleLimitController.text.trim());
    if (parsedLimit == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid article count.')),
      );
      return;
    }

    await provider.updateArticleLimit(parsedLimit);
    _articleLimitController.text = provider.articleLimit.toString();
  }

  String _formatPublishedDate(DateTime? dateTime) {
    if (dateTime == null) {
      return 'Date unavailable';
    }

    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final monthName = months[dateTime.month - 1];
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');

    return '${dateTime.day.toString().padLeft(2, '0')} $monthName ${dateTime.year} • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NewsProvider>(
      builder: (context, provider, _) {
        _seedControllers(provider);

        final theme = Theme.of(context);
        final visibleArticles = provider.filteredArticles;

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: theme.brightness == Brightness.dark
                    ? const [
                        Color(0xFF020617),
                        Color(0xFF0F172A),
                        Color(0xFF111827),
                      ]
                    : const [
                        Color(0xFFE0F2FE),
                        Color(0xFFF8FAFC),
                        Color(0xFFF1F5F9),
                      ],
              ),
            ),
            child: SafeArea(
              child: RefreshIndicator(
                onRefresh: provider.refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    _Header(
                      isDarkMode: provider.isDarkModeEnabled,
                      onThemeToggle: provider.toggleDarkMode,
                      subtitle:
                          provider.errorMessage ??
                          'Track the latest headlines, then narrow them down by title or author.',
                    ),
                    const SizedBox(height: 16),
                    _ControlPanel(
                      apiKeyController: _apiKeyController,
                      keywordController: _keywordController,
                      filterController: _filterController,
                      articleLimitController: _articleLimitController,
                      searchScope: provider.searchScope,
                      hasApiKey: provider.apiKey.trim().isNotEmpty,
                      onApiKeySaved: () => _saveApiKey(provider),
                      onKeywordSearch: () => _submitKeywordSearch(provider),
                      onFilterChanged: provider.updateFilterQuery,
                      onArticleLimitSubmit: () => _submitArticleLimit(provider),
                      onSearchScopeChanged: provider.updateSearchScope,
                      onKeywordSubmitted: (_) => _submitKeywordSearch(provider),
                      onFilterSubmitted: (_) =>
                          provider.updateFilterQuery(_filterController.text),
                      isLoading: provider.isLoading,
                      articleLimit: provider.articleLimit,
                    ),
                    const SizedBox(height: 16),
                    if (provider.isLoading && provider.articles.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: LinearProgressIndicator(minHeight: 3),
                      ),
                    if (provider.errorMessage != null &&
                        provider.articles.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _ErrorBanner(message: provider.errorMessage!),
                    ],
                    const SizedBox(height: 12),
                    _SummaryRow(
                      totalArticles: provider.articles.length,
                      visibleArticles: visibleArticles.length,
                      query: provider.keywordQuery,
                    ),
                    const SizedBox(height: 12),
                    if (provider.isLoading && provider.articles.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 120),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (provider.errorMessage != null &&
                        provider.articles.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 88),
                        child: _EmptyState(
                          title: 'Unable to load news',
                          message: provider.errorMessage!,
                          actionLabel: 'Try again',
                          onAction: provider.refresh,
                        ),
                      )
                    else if (visibleArticles.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 88),
                        child: _EmptyState(
                          title: 'No matching articles',
                          message:
                              'Try a different title or author filter, or broaden the keyword search.',
                        ),
                      )
                    else
                      ...visibleArticles.map(
                        (article) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ArticleCard(
                            article: article,
                            onTap: () => ArticleCard.openArticle(article.url),
                            formatPublishedDate: _formatPublishedDate,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.isDarkMode,
    required this.onThemeToggle,
    required this.subtitle,
  });

  final bool isDarkMode;
  final Future<void> Function() onThemeToggle;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          colors: theme.brightness == Brightness.dark
              ? const [Color(0xFF0F172A), Color(0xFF134E4A)]
              : const [Color(0xFF0F766E), Color(0xFF22C55E)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'GNews Reader',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: onThemeToggle,
                color: Colors.white,
                icon: Icon(
                  isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ControlPanel extends StatelessWidget {
  const _ControlPanel({
    required this.apiKeyController,
    required this.keywordController,
    required this.filterController,
    required this.articleLimitController,
    required this.searchScope,
    required this.hasApiKey,
    required this.onApiKeySaved,
    required this.onKeywordSearch,
    required this.onFilterChanged,
    required this.onArticleLimitSubmit,
    required this.onSearchScopeChanged,
    required this.onKeywordSubmitted,
    required this.onFilterSubmitted,
    required this.isLoading,
    required this.articleLimit,
  });

  final TextEditingController apiKeyController;
  final TextEditingController keywordController;
  final TextEditingController filterController;
  final TextEditingController articleLimitController;
  final SearchScope searchScope;
  final bool hasApiKey;
  final VoidCallback onApiKeySaved;
  final VoidCallback onKeywordSearch;
  final ValueChanged<String> onFilterChanged;
  final VoidCallback onArticleLimitSubmit;
  final ValueChanged<SearchScope> onSearchScopeChanged;
  final ValueChanged<String> onKeywordSubmitted;
  final ValueChanged<String> onFilterSubmitted;
  final bool isLoading;
  final int articleLimit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Search and filters',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: apiKeyController,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'GNews API key',
                hintText: hasApiKey
                    ? 'Saved locally on this device'
                    : 'Paste your API key here',
                prefixIcon: const Icon(Icons.key_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onApiKeySaved,
                    icon: const Icon(Icons.lock_open_outlined),
                    label: Text(hasApiKey ? 'Update key' : 'Save key'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    hasApiKey
                        ? 'Key configured'
                        : 'Add a key to fetch live articles',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: keywordController,
              textInputAction: TextInputAction.search,
              onSubmitted: onKeywordSubmitted,
              decoration: const InputDecoration(
                labelText: 'Keyword query',
                hintText: 'Search GNews by keyword',
                prefixIcon: Icon(Icons.travel_explore_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isLoading ? null : onKeywordSearch,
                    icon: const Icon(Icons.search),
                    label: const Text('Fetch news'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: articleLimitController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Articles (N)',
                      hintText: '10',
                      prefixIcon: Icon(Icons.format_list_numbered_outlined),
                    ),
                    onSubmitted: (_) => onArticleLimitSubmit(),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: isLoading ? null : onArticleLimitSubmit,
                  child: const Text('Apply'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: filterController,
              textInputAction: TextInputAction.search,
              onChanged: onFilterChanged,
              onSubmitted: onFilterSubmitted,
              decoration: const InputDecoration(
                labelText: 'Filter current articles',
                hintText: 'Search by title or author',
                prefixIcon: Icon(Icons.filter_alt_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: SearchScope.values
                  .map((scope) {
                    return ChoiceChip(
                      label: Text(scope.label),
                      selected: searchScope == scope,
                      onSelected: (_) => onSearchScopeChanged(scope),
                    );
                  })
                  .toList(growable: false),
            ),
            const SizedBox(height: 12),
            Text(
              'Fetched $articleLimit articles per request.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.totalArticles,
    required this.visibleArticles,
    required this.query,
  });

  final int totalArticles;
  final int visibleArticles;
  final String query;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: 'Loaded',
            value: totalArticles.toString(),
            icon: Icons.newspaper_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            label: 'Visible',
            value: visibleArticles.toString(),
            icon: Icons.visibility_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            label: 'Query',
            value: query,
            icon: Icons.travel_explore_outlined,
            compact: true,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    this.compact = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: compact ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: theme.colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.rss_feed_outlined,
                  size: 52,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () => onAction!(),
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
