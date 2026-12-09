part of 'content_search_cubit.dart';

/// The search box's results, for [query] in [language].
sealed class ContentSearchState {
  const ContentSearchState({required this.language, required this.query});

  final ContentLanguage language;
  final String query;
}

/// Nothing to search yet (a recipe search needs two letters).
final class ContentSearchIdle extends ContentSearchState {
  const ContentSearchIdle({required super.language, required super.query});
}

final class ContentSearchLoading extends ContentSearchState {
  const ContentSearchLoading({required super.language, required super.query});
}

final class ContentSearchLoaded extends ContentSearchState {
  const ContentSearchLoaded({
    required super.language,
    required super.query,
    required this.items,
  });

  final List<ContentItem> items;
}

final class ContentSearchFailed extends ContentSearchState {
  const ContentSearchFailed({
    required super.language,
    required super.query,
    required this.failure,
  });

  final Failure failure;
}
