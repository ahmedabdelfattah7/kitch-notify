import 'dart:async';

import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/content_item.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/tap_target.dart';
import 'package:kitch_notify/features/compose/domain/repositories/content_repository.dart';

const fattahEn = ContentItem(id: '27795', title: 'Mexican Chicken Fattah');
const fattahAr = ContentItem(id: '27796', title: 'فتة الدجاج المكسيكية');
const egyptianEn = ContentItem(
  id: '124',
  title: 'Egyptian',
  taxonomy: CategoryTaxonomy.cuisine,
);
const egyptianAr = ContentItem(
  id: '160',
  title: 'مصري',
  taxonomy: CategoryTaxonomy.cuisine,
);

const upstreamDown = FailureResult<Never>(
  Failure(FailureKind.server, code: 'upstream', statusCode: 502),
);

typedef SearchHandler = Future<Result<List<ContentItem>>> Function(
  ContentKind kind,
  ContentLanguage language,
  String query,
);

/// A [ContentRepository] over fixed answers that records every call.
final class FakeContentRepository implements ContentRepository {
  /// Answers searches; by default every search finds [fattahEn] in English
  /// and [fattahAr] in Arabic.
  SearchHandler onSearch = (_, language, _) async =>
      Success([if (language == ContentLanguage.en) fattahEn else fattahAr]);

  Result<ContentPair> pairResult = const Success(
    ContentPair(en: fattahEn, ar: fattahAr),
  );

  /// When set, pair lookups wait for it.
  Completer<void>? pairGate;

  final searches = <(ContentKind, ContentLanguage, String)>[];
  final pairs = <(ContentKind, ContentLanguage, ContentItem)>[];
  final previews = <TapTarget>[];

  @override
  Future<Result<List<ContentItem>>> search(
    ContentKind kind,
    ContentLanguage language,
    String query,
  ) {
    searches.add((kind, language, query));
    return onSearch(kind, language, query);
  }

  @override
  Future<Result<ContentPair>> pair(
    ContentKind kind,
    ContentLanguage language,
    ContentItem item,
  ) async {
    pairs.add((kind, language, item));
    final result = pairResult;
    await pairGate?.future;
    return result;
  }

  /// A simplified version of the API's payload: enough to see what was sent.
  @override
  Future<Result<Map<String, String>>> previewData(TapTarget target) async {
    previews.add(target);
    final TapTarget(:destination, :en, :ar) = target;
    if (destination == TapDestination.home) return const Success({});
    final name = destination.name;
    return Success({
      'type': name,
      if (en != null) '${name}Id_en': en.id,
      if (ar != null) '${name}Id_ar': ar.id,
    });
  }
}
