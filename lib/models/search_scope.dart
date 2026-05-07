enum SearchScope { all, title, author }

extension SearchScopeLabel on SearchScope {
  String get label {
    switch (this) {
      case SearchScope.all:
        return 'All';
      case SearchScope.title:
        return 'Title';
      case SearchScope.author:
        return 'Author';
    }
  }
}
