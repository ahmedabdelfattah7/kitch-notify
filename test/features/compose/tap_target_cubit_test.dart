import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/content_item.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/tap_target.dart';
import 'package:kitch_notify/features/compose/presentation/cubit/tap_target_cubit.dart';

import '../../helpers/content_fakes.dart';

void main() {
  late FakeContentRepository repository;
  late TapTargetCubit cubit;

  setUp(() {
    repository = FakeContentRepository();
    cubit = TapTargetCubit(repository);
  });
  tearDown(() => cubit.close());

  Map<String, String>? previewData() => switch (cubit.state.preview) {
    PayloadPreviewReady(:final data) => data,
    _ => null,
  };

  test('starts on Home, which sends no data', () async {
    cubit.start();
    await pumpEventQueue();

    expect(cubit.state.destination, TapDestination.home);
    expect(cubit.state.isComplete, isTrue);
    expect(previewData(), isEmpty);
  });

  test('picking in English fills in the Arabic version', () async {
    cubit.selectDestination(TapDestination.recipe);
    expect(cubit.state.isComplete, isFalse);

    final picking = cubit.pick(fattahEn, ContentLanguage.en);
    expect(cubit.state.pairing, PairingStatus.finding);
    expect(cubit.state.missingLanguage, isNull);
    await picking;
    await pumpEventQueue();

    expect(repository.pairs.single, (
      ContentKind.recipe,
      ContentLanguage.en,
      fattahEn,
    ));
    expect(cubit.state.en, fattahEn);
    expect(cubit.state.ar, fattahAr);
    expect(cubit.state.pairing, PairingStatus.done);
    expect(cubit.state.missingLanguage, isNull);
    expect(previewData(), {
      'type': 'recipe',
      'recipeId_en': '27795',
      'recipeId_ar': '27796',
    });
  });

  test('picking in Arabic fills in the English version', () async {
    cubit.selectDestination(TapDestination.category);
    repository.pairResult = const Success(
      ContentPair(en: egyptianEn, ar: egyptianAr),
    );

    await cubit.pick(egyptianAr, ContentLanguage.ar);

    expect(cubit.state.en, egyptianEn);
    expect(cubit.state.ar, egyptianAr);
  });

  test('no translation: asks for the missing language', () async {
    cubit.selectDestination(TapDestination.recipe);
    repository.pairResult = const Success(ContentPair(en: fattahEn));

    await cubit.pick(fattahEn, ContentLanguage.en);

    expect(cubit.state.pairing, PairingStatus.done);
    expect(cubit.state.missingLanguage, ContentLanguage.ar);
    expect(cubit.state.isComplete, isTrue);
  });

  test('a failed lookup can be fixed by picking the other language', () async {
    cubit.selectDestination(TapDestination.recipe);
    repository.pairResult = upstreamDown;

    await cubit.pick(fattahEn, ContentLanguage.en);
    expect(cubit.state.pairing, PairingStatus.failed);
    expect(cubit.state.missingLanguage, ContentLanguage.ar);

    await cubit.pick(fattahAr, ContentLanguage.ar);
    await pumpEventQueue();

    expect(repository.pairs, hasLength(1));
    expect(cubit.state.en, fattahEn);
    expect(cubit.state.ar, fattahAr);
    expect(cubit.state.pairing, PairingStatus.done);
    expect(cubit.state.missingLanguage, isNull);
  });

  test('a lookup that ends after the destination changed is dropped', () async {
    cubit.selectDestination(TapDestination.recipe);
    final gate = repository.pairGate = Completer<void>();

    final picking = cubit.pick(fattahEn, ContentLanguage.en);
    cubit.selectDestination(TapDestination.chef);
    gate.complete();
    await picking;

    expect(cubit.state.destination, TapDestination.chef);
    expect(cubit.state.hasPick, isFalse);
    expect(cubit.state.pairing, PairingStatus.none);
  });

  test('a lookup that ends after Change is dropped', () async {
    cubit.selectDestination(TapDestination.recipe);
    final gate = repository.pairGate = Completer<void>();

    final picking = cubit.pick(fattahEn, ContentLanguage.en);
    cubit.clearPick();
    gate.complete();
    await picking;

    expect(cubit.state.hasPick, isFalse);
  });

  test('"All recipes" sends no id, even with a pick', () async {
    cubit.selectDestination(TapDestination.recipe);
    await cubit.pick(fattahEn, ContentLanguage.en);

    cubit.setOpensList(true);
    await pumpEventQueue();

    expect(cubit.state.target.opensList, isTrue);
    expect(cubit.state.isComplete, isTrue);
    expect(cubit.state.missingLanguage, isNull);
    expect(previewData(), {'type': 'recipe'});
  });

  test('only the newest preview is kept', () async {
    cubit.selectDestination(TapDestination.recipe);
    cubit.selectDestination(TapDestination.brand);
    await pumpEventQueue();

    expect(repository.previews, hasLength(2));
    expect(previewData(), {'type': 'brand'});
  });
}
