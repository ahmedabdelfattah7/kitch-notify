import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitch_notify/core/error/failure.dart';
import 'package:kitch_notify/core/result/result.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/campaign.dart';
import 'package:kitch_notify/features/campaigns/domain/entities/tap_target.dart';
import 'package:kitch_notify/features/compose/domain/compose_validation.dart';
import 'package:kitch_notify/features/compose/presentation/cubit/compose_cubit.dart';

import '../../helpers/campaign_fakes.dart';

void main() {
  final now = DateTime(2026, 12, 9, 18, 2);
  late FakeCampaignRepository campaigns;
  late FakeTemplateRepository templates;
  late ComposeCubit cubit;
  var ids = 0;

  setUp(() {
    ids = 0;
    campaigns = FakeCampaignRepository();
    templates = FakeTemplateRepository();
    cubit = ComposeCubit(
      campaigns: campaigns,
      templates: templates,
      now: () => now,
      newId: () => 'id-${ids++}',
    );
  });
  tearDown(() => cubit.close());

  void write() => cubit
    ..setTitle('  New this week ')
    ..setBody('Try the fattah.');

  test('an empty form is not ready and turns errors on', () {
    expect(cubit.checkReady(targetComplete: true), isFalse);
    expect(cubit.state.showErrors, isTrue);
    expect(cubit.state.problems(targetComplete: false, now: now), [
      ComposeProblem.target,
      ComposeProblem.title,
      ComposeProblem.body,
    ]);
  });

  test('sends the trimmed text once, even when submitted twice', () async {
    write();
    campaigns.createGate = Completer<void>();

    final first = cubit.submit(fattahTarget, targetComplete: true);
    final second = cubit.submit(fattahTarget, targetComplete: true);
    campaigns.createGate!.complete();
    await Future.wait([first, second]);

    expect(campaigns.created, hasLength(1));
    final draft = campaigns.created.single;
    expect(draft.id, 'id-0');
    expect(draft.content.title, 'New this week');
    expect(draft.sendAt, isNull);
    expect(cubit.state.submit, isA<Submitted>());
  });

  test('an incomplete destination is never sent', () async {
    write();
    await cubit.submit(
      const TapTarget(TapDestination.recipe),
      targetComplete: false,
    );
    expect(campaigns.created, isEmpty);
  });

  test('scheduling defaults to a round time far enough ahead', () {
    cubit.setTiming(SendTiming.schedule);

    final sendAt = cubit.state.sendAt!;
    expect(sendAt.minute % 15, 0);
    expect(sendAt.difference(now) >= scheduleMinLead, isTrue);
    expect(cubit.state.sendAtError(now), isNull);
  });

  test('a send time under five minutes away is refused locally', () async {
    write();
    cubit
      ..setTiming(SendTiming.schedule)
      ..setSendAt(now.add(const Duration(minutes: 2)));

    await cubit.submit(fattahTarget, targetComplete: true);

    expect(campaigns.created, isEmpty);
    expect(cubit.state.sendAtError(now), SendAtError.tooSoon);
    // Reported, so a confirmed send that turned too soon isn't silent.
    expect(
      cubit.state.submit,
      isA<SubmitFailed>().having(
        (s) => s.failure.code,
        'code',
        'send_at_too_soon',
      ),
    );
  });

  test('a scheduled send carries its time', () async {
    write();
    final at = now.add(const Duration(hours: 3));
    cubit
      ..setTiming(SendTiming.schedule)
      ..setSendAt(at);

    await cubit.submit(fattahTarget, targetComplete: true);

    expect(campaigns.created.single.sendAt, at);
  });

  test('a recorded send gets a fresh id; a failed one keeps it', () async {
    write();
    campaigns.createResult = const FailureResult(Failure(FailureKind.network));
    await cubit.submit(fattahTarget, targetComplete: true);
    expect(cubit.state.submit, isA<SubmitFailed>());
    cubit.acknowledgeSubmit();
    expect(cubit.state.campaignId, 'id-0');

    campaigns.createResult = null;
    await cubit.submit(fattahTarget, targetComplete: true);
    cubit.acknowledgeSubmit();
    expect(cubit.state.campaignId, 'id-1');
  });

  test('finishing a template save leaves a running test send alone', () async {
    write();
    campaigns.testGate = Completer<void>();
    final testSend = cubit.sendTest(fattahTarget, targetComplete: true);

    await cubit.saveTemplate(fattahTarget, name: 'Weekly');
    cubit.clearTemplateSaveResult();

    // Still running, so a second click is still ignored.
    expect(cubit.state.test, isA<SideRunning<TestSendResult>>());
    await cubit.sendTest(fattahTarget, targetComplete: true);
    expect(campaigns.tests, hasLength(1));

    campaigns.testGate!.complete();
    await testSend;
    expect(cubit.state.test, isA<SideDone<TestSendResult>>());
  });

  test('a test send needs the text but not a send time', () async {
    cubit.setTiming(SendTiming.schedule);
    cubit.setSendAt(now);
    await cubit.sendTest(fattahTarget, targetComplete: true);
    expect(campaigns.tests, isEmpty);

    write();
    await cubit.sendTest(
      fattahTarget,
      targetComplete: true,
      deviceToken: ' token ',
    );
    expect(campaigns.tests.single.token, 'token');
    expect(cubit.state.test, isA<SideDone<TestSendResult>>());
  });

  test('loading a template restores it and saving overwrites it', () async {
    await cubit.loadTemplate(template().id);

    expect(cubit.state.title, 'New this week');
    expect(cubit.state.audience, Audience.android);
    expect(cubit.state.restored?.destination, TapDestination.recipe);
    expect(cubit.state.restoreCount, 1);

    await cubit.saveTemplate(fattahTarget, name: 'Weekly', overwrite: true);
    expect(templates.updatedDrafts.single.id, template().id);
    expect(templates.createdDrafts, isEmpty);

    await cubit.saveTemplate(fattahTarget, name: 'Copy');
    expect(templates.createdDrafts.single.name, 'Copy');
  });

  test('a template that fails to load leaves the form as it was', () async {
    templates.byIdResult = const FailureResult(
      Failure(FailureKind.notFound, code: 'not_found'),
    );
    write();

    await cubit.loadTemplate('missing');

    expect(cubit.state.load, LoadStatus.failed);
    expect(cubit.state.title, '  New this week ');
  });

  test('starting over clears the form and resets the destination', () {
    write();
    cubit.startOver();

    expect(cubit.state.title, isEmpty);
    expect(cubit.state.campaignId, 'id-1');
    expect(cubit.state.restored?.destination, TapDestination.home);
  });

  test('a send goes to the audience picked', () async {
    write();
    cubit.setAudience(Audience.ios);

    await cubit.submit(fattahTarget, targetComplete: true);

    expect(campaigns.created.single.audience, Audience.ios);
    expect(
      cubit.state.submit,
      isA<Submitted>().having(
        (s) => s.campaign.audience,
        'audience',
        Audience.ios,
      ),
    );
  });

  test('a send from a template goes to its audience', () async {
    await cubit.loadTemplate(template().id);

    await cubit.submit(fattahTarget, targetComplete: true);

    expect(campaigns.created.single.audience, Audience.android);
  });

  test('copying a campaign keeps its audience', () async {
    campaigns.byIdResult = Success(campaign(audience: Audience.ios));

    await cubit.loadCampaign(campaign().id);

    expect(cubit.state.audience, Audience.ios);
  });

  test('starting over sends to everyone again', () {
    cubit
      ..setAudience(Audience.ios)
      ..startOver();

    expect(cubit.state.audience, Audience.all);
  });
}
