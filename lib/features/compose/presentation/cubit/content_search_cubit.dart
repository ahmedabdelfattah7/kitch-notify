import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import '../../domain/repositories/content_repository.dart';

part 'content_search_state.dart';

/// Searches one kind of Kitch content as the user types.
///
/// Typing is debounced, and a response is dropped once a newer search has
/// started, so results never arrive out of order.
class ContentSearchCubit extends Cubit<ContentSearchState> {
  ContentSearchCubit({
    required this._repository,
    required this.kind,
    ContentLanguage language = ContentLanguage.en,
    this._debounce = const Duration(milliseconds: 300),
  }) : _language = language,
       super(ContentSearchIdle(language: language, query: ''));

  final ContentRepository _repository;
  final Duration _debounce;
  final ContentKind kind;

  ContentLanguage _language;
  String _query = '';
  Timer? _timer;
  int _generation = 0;

  /// Lists popular items straight away where that makes sense.
  void start() {
    if (_canSearch(_query)) unawaited(_run());
  }

  void queryChanged(String query) {
    final trimmed = query.trim();
    if (trimmed == _query) return;
    _query = trimmed;
    _timer?.cancel();
    if (_canSearch(trimmed)) {
      _timer = Timer(_debounce, () => unawaited(_run()));
    } else {
      _generation++;
      emit(ContentSearchIdle(language: _language, query: trimmed));
    }
  }

  void languageChanged(ContentLanguage language) {
    if (language == _language) return;
    _language = language;
    _timer?.cancel();
    if (_canSearch(_query)) {
      unawaited(_run());
    } else {
      _generation++;
      emit(ContentSearchIdle(language: language, query: _query));
    }
  }

  Future<void> retry() => _run();

  bool _canSearch(String query) =>
      kind != ContentKind.recipe || query.length >= 2;

  Future<void> _run() async {
    final generation = ++_generation;
    final language = _language;
    final query = _query;
    emit(ContentSearchLoading(language: language, query: query));
    final result = await _repository.search(kind, language, query);
    if (isClosed || generation != _generation) return;
    emit(switch (result) {
      Success(:final value) => ContentSearchLoaded(
        language: language,
        query: query,
        items: value,
      ),
      FailureResult(:final failure) => ContentSearchFailed(
        language: language,
        query: query,
        failure: failure,
      ),
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
