import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/tap_target.dart';
import '../../../campaigns/presentation/widgets/content_labels.dart';
import '../cubit/tap_target_cubit.dart';
import 'content_search_panel.dart';
import 'missing_language_panel.dart';
import 'payload_preview_panel.dart';
import 'picked_content_card.dart';

/// "When tapped, open": pick a screen, then (for content) one item or its
/// list. Picking in one language fills in the other automatically.
class TapTargetCard extends StatelessWidget {
  const TapTargetCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cubit = context.read<TapTargetCubit>();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.touch_app_outlined, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.tapTargetTitle,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.tapTargetSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            BlocSelector<TapTargetCubit, TapTargetState, TapDestination>(
              selector: (state) => state.destination,
              builder: (context, selected) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final destination in TapDestination.values)
                    ChoiceChip(
                      avatar: Icon(destinationIcon(destination), size: 18),
                      label: Text(l10n.destinationLabel(destination)),
                      selected: destination == selected,
                      showCheckmark: false,
                      onSelected: (_) => cubit.selectDestination(destination),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            BlocBuilder<TapTargetCubit, TapTargetState>(
              buildWhen: (before, after) =>
                  before.destination != after.destination ||
                  before.opensList != after.opensList ||
                  before.en != after.en ||
                  before.ar != after.ar ||
                  before.pairing != after.pairing,
              builder: (context, state) => _DestinationDetails(state: state),
            ),
            const SizedBox(height: 12),
            const Divider(height: 24),
            BlocBuilder<TapTargetCubit, TapTargetState>(
              buildWhen: (before, after) =>
                  before.preview != after.preview ||
                  before.isComplete != after.isComplete,
              builder: (context, state) => PayloadPreviewPanel(
                preview: state.preview,
                isComplete: state.isComplete,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DestinationDetails extends StatelessWidget {
  const _DestinationDetails({required this.state});

  final TapTargetState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<TapTargetCubit>();
    final kind = state.destination.contentKind;

    if (kind == null) {
      return _Help(
        state.destination == TapDestination.home
            ? l10n.destinationHomeHelp
            : l10n.destinationFavouritesHelp,
      );
    }

    final missing = state.missingLanguage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: false,
                label: Text(l10n.specificLabel(kind)),
              ),
              ButtonSegment(value: true, label: Text(l10n.allLabel(kind))),
            ],
            selected: {state.opensList},
            onSelectionChanged: (selection) =>
                cubit.setOpensList(selection.first),
          ),
        ),
        const SizedBox(height: 16),
        if (state.opensList)
          _Help(l10n.allHelp(kind))
        else if (!state.hasPick)
          ContentSearchPanel(
            key: ValueKey('search-${kind.name}'),
            kind: kind,
            onPicked: cubit.pick,
          )
        else ...[
          PickedContentCard(
            kind: kind,
            state: state,
            onChange: cubit.clearPick,
          ),
          if (missing != null) ...[
            const SizedBox(height: 16),
            MissingLanguagePanel(
              kind: kind,
              language: missing,
              lookupFailed: state.pairing == PairingStatus.failed,
              onPicked: cubit.pick,
            ),
          ],
        ],
      ],
    );
  }
}

class _Help extends StatelessWidget {
  const _Help(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.info_outline, size: 18, color: AppColors.textMuted),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ),
    ],
  );
}
