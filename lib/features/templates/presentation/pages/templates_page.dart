import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/bloc/load_state.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/notification_template.dart';
import '../../../campaigns/domain/repositories/campaign_repositories.dart';
import '../../../campaigns/presentation/cubit/templates_cubit.dart';
import '../../../campaigns/presentation/widgets/campaign_labels.dart';

/// Saved notifications the team starts from.
class TemplatesPage extends StatelessWidget {
  const TemplatesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        TemplatesCubit(context.read<TemplateRepository>())..load(),
    child: const TemplatesView(),
  );
}

class TemplatesView extends StatelessWidget {
  const TemplatesView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<TemplatesCubit>();
    return BlocConsumer<TemplatesCubit, TemplatesState>(
      listenWhen: (previous, current) =>
          previous.notice?.id != current.notice?.id,
      listener: (context, state) {
        switch (state.notice) {
          case ActionNotice(failure: final failure?):
            showErrorSnackbar(context, l10n.campaignFailure(failure));
          case ActionNotice():
            showSuccessSnackbar(context, l10n.templateDeleted);
          case null:
            break;
        }
      },
      builder: (context, state) => PageBody(
        children: [
          PageHeading(
            title: l10n.navTemplates,
            subtitle: l10n.templatesIntro,
            action: IconButton(
              tooltip: l10n.refresh,
              onPressed: cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: switch (state.items) {
              Loading() => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              LoadFailed(:final failure) => ListMessage(
                icon: Icons.cloud_off_outlined,
                message: l10n.campaignFailure(failure),
                actionLabel: l10n.retry,
                onAction: cubit.load,
                isError: true,
              ),
              Loaded(value: []) => ListMessage(
                icon: Icons.bookmarks_outlined,
                message: l10n.templatesEmpty,
                actionLabel: l10n.navCompose,
                onAction: () => context.go(Routes.compose),
              ),
              Loaded(:final value) => Column(
                children: [
                  for (final (index, template) in value.indexed) ...[
                    if (index > 0) const Divider(height: 1),
                    _TemplateTile(
                      key: ValueKey(template.id),
                      template: template,
                      deleting: state.deleting.contains(template.id),
                    ),
                  ],
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({
    super.key,
    required this.template,
    required this.deleting,
  });

  final NotificationTemplate template;
  final bool deleting;

  Future<void> _confirmDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<TemplatesCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteTemplateTitle),
        content: Text(l10n.deleteTemplateBody(template.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.delete(template.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.textMuted,
    );
    final title = template.content.title;
    return InkWell(
      onTap: () => context.go(composeFromTemplatePath(template.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                destinationIconFor(template.target.destination),
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(template.name, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    title.isEmpty ? l10n.templateNoText : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontStyle: title.isEmpty ? FontStyle.italic : null,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(l10n.audienceLabel(template.audience), style: muted),
                      Text(l10n.targetSummary(template.target), style: muted),
                      Text(
                        l10n.updatedBy(
                          template.updatedBy.name,
                          formatDateTime(context, template.updatedAt),
                        ),
                        style: muted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.tonal(
              onPressed: () => context.go(composeFromTemplatePath(template.id)),
              child: Text(l10n.useTemplate),
            ),
            const SizedBox(width: 4),
            if (deleting)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              IconButton(
                tooltip: l10n.deleteNamed(template.name),
                onPressed: () => _confirmDelete(context),
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
      ),
    );
  }
}
