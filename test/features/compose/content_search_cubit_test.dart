import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/content_item.dart';
import 'package:kitch_notify/features/compose/presentation/cubit/content_search_cubit.dart';

import '../../helpers/content_fakes.dart';

void main() {
  late FakeContentRepository repository;

  setUp(() => repository = FakeContentRepository());

  ContentSearchCubit build(ContentKind kind) {
    final cubit = ContentSearchCubit(
      repository: repository,
      kind: kind,
      debounce: Duration.zero,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('categories list popular items straight away', () async {
    repository.onSearch = (_, _, _) async => const Success([egyptianEn]);
    final cubit = build(ContentKind.category)..start();

    expect(cubit.state, isA<ContentSearchLoading>());
    await pumpEventQueue();

    expect(repository.searches.single, (
      ContentKind.category,
      ContentLanguage.en,
      '',
    ));
    expect(
      cubit.state,
      isA<ContentSearchLoaded>().having((s) => s.items, 'items', [egyptianEn]),
    );
  });

  test('recipes wait for two letters', () async {
    final cubit = build(ContentKind.recipe)..start();
    cubit.queryChanged('c');
    await pumpEventQueue();

    expect(repository.searches, isEmpty);
    expect(cubit.state, isA<ContentSearchIdle>());

    cubit.queryChanged(' ch ');
    await pumpEventQueue();

    expect(repository.searches.single.$3, 'ch');
    expect(cubit.state, isA<ContentSearchLoaded>());
  });

  test('typing quickly runs one search, once typing pauses', () {
    fakeAsync((async) {
      final cubit = ContentSearchCubit(
        repository: repository,
        kind: ContentKind.recipe,
        debounce: const Duration(milliseconds: 200),
      );
      addTearDown(cubit.close);

      cubit.queryChanged('ch');
      async.elapse(const Duration(milliseconds: 150));
      cubit.queryChanged('chi');
      async.elapse(const Duration(milliseconds: 150));
      cubit.queryChanged('chicken');
      async.elapse(const Duration(milliseconds: 199));
      expect(repository.searches, isEmpty);

      async.elapse(const Duration(milliseconds: 1));
      expect(repository.searches.map((s) => s.$3), ['chicken']);
      expect(cubit.state, isA<ContentSearchLoaded>());
    });
  });

  test('an older response that arrives late is dropped', () async {
    final slow = Completer<Result<List<ContentItem>>>();
    repository.onSearch = (_, _, query) =>
        query == 'ch' ? slow.future : Future.value(const Success([fattahEn]));
    final cubit = build(ContentKind.recipe);

    cubit.queryChanged('ch');
    await pumpEventQueue();
    cubit.queryChanged('chicken');
    await pumpEventQueue();
    slow.complete(const Success([]));
    await pumpEventQueue();

    expect(
      cubit.state,
      isA<ContentSearchLoaded>()
          .having((s) => s.query, 'query', 'chicken')
          .having((s) => s.items, 'items', [fattahEn]),
    );
  });

  test('switching language searches again in Arabic', () async {
    final cubit = build(ContentKind.recipe)..queryChanged('فتة');
    await pumpEventQueue();

    cubit.languageChanged(ContentLanguage.ar);
    await pumpEventQueue();

    expect(repository.searches.last, (
      ContentKind.recipe,
      ContentLanguage.ar,
      'فتة',
    ));
    expect(
      cubit.state,
      isA<ContentSearchLoaded>()
          .having((s) => s.language, 'language', ContentLanguage.ar)
          .having((s) => s.items, 'items', [fattahAr]),
    );
  });

  test('a failure can be retried', () async {
    repository.onSearch = (_, _, _) async => upstreamDown;
    final cubit = build(ContentKind.brand)..start();
    await pumpEventQueue();

    expect(
      cubit.state,
      isA<ContentSearchFailed>().having(
        (s) => s.failure.kind,
        'kind',
        FailureKind.server,
      ),
    );

    repository.onSearch = (_, _, _) async => const Success([]);
    await cubit.retry();

    expect(cubit.state, isA<ContentSearchLoaded>());
  });
}
