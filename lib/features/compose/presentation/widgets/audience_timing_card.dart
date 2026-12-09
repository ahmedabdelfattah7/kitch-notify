import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/presentation/widgets/campaign_labels.dart';
import '../../domain/compose_validation.dart';
import '../cubit/compose_cubit.dart';
import 'section_card.dart';

/// Who receives it, and when.
class AudienceTimingCard extends StatelessWidget {
  const AudienceTimingCard({super.key, required this.now});

  /// The clock, so tests can pin "now".
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cubit = context.read<ComposeCubit>();
    final state = context.watch<ComposeCubit>().state;
    final sendAtError = state.showErrors ? state.sendAtError(now()) : null;

    return SectionCard(
      icon: Icons.campaign_outlined,
      title: l10n.audienceTitle,
      subtitle: l10n.audienceSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<Audience>(
            showSelectedIcon: false,
            segments: [
              for (final audience in Audience.values)
                ButtonSegment(
                  value: audience,
                  icon: Icon(audienceIcon(audience), size: 18),
                  label: Text(l10n.audienceLabel(audience)),
                ),
            ],
            selected: {state.audience},
            onSelectionChanged: (selection) =>
                cubit.setAudience(selection.first),
          ),
          const SizedBox(height: 8),
          Text(
            switch (state.audience) {
              Audience.all => l10n.audienceAllHelp,
              Audience.android => l10n.audienceAndroidHelp,
              Audience.ios => l10n.audienceIosHelp,
            },
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 24),
          Text(l10n.timingTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          SegmentedButton<SendTiming>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: SendTiming.now,
                icon: const Icon(Icons.send_outlined, size: 18),
                label: Text(l10n.timingNow),
              ),
              ButtonSegment(
                value: SendTiming.schedule,
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text(l10n.timingSchedule),
              ),
            ],
            selected: {state.timing},
            onSelectionChanged: (selection) => cubit.setTiming(selection.first),
          ),
          if (state.timing == SendTiming.schedule) ...[
            const SizedBox(height: 16),
            _SchedulePicker(
              sendAt: state.sendAt,
              now: now,
              onChanged: cubit.setSendAt,
            ),
            if (sendAtError != null) ...[
              const SizedBox(height: 8),
              Text(
                switch (sendAtError) {
                  SendAtError.missing => l10n.sendAtMissing,
                  SendAtError.tooSoon => l10n.sendAtTooSoon,
                  SendAtError.tooFar => l10n.sendAtTooFar,
                },
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SchedulePicker extends StatelessWidget {
  const _SchedulePicker({
    required this.sendAt,
    required this.now,
    required this.onChanged,
  });

  final DateTime? sendAt;
  final DateTime Function() now;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final at = sendAt ?? now();
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today_outlined, size: 18),
          label: Text(DateFormat.yMMMEd(locale).format(at)),
          onPressed: () async {
            final today = now();
            final first = DateTime(today.year, today.month, today.day);
            final last = today.add(scheduleMaxLead);
            final picked = await showDatePicker(
              context: context,
              // A draft's date may have passed while the form stayed open.
              initialDate: at.isBefore(first)
                  ? first
                  : at.isAfter(last)
                  ? last
                  : at,
              firstDate: first,
              lastDate: last,
            );
            if (picked == null) return;
            onChanged(
              DateTime(
                picked.year,
                picked.month,
                picked.day,
                at.hour,
                at.minute,
              ),
            );
          },
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.schedule_outlined, size: 18),
          label: Text(DateFormat.jm(locale).format(at)),
          onPressed: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.fromDateTime(at),
            );
            if (picked == null) return;
            onChanged(
              DateTime(at.year, at.month, at.day, picked.hour, picked.minute),
            );
          },
        ),
        Text(
          l10n.yourTimeZone(_utcOffset(at)),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }

  /// "UTC+2", "UTC-3:30".
  static String _utcOffset(DateTime time) {
    final offset = time.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final hours = offset.inHours.abs();
    final minutes = offset.inMinutes.abs() % 60;
    return 'UTC$sign$hours${minutes == 0 ? '' : ':${'$minutes'.padLeft(2, '0')}'}';
  }
}
