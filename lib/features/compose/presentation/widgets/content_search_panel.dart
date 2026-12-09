import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import '../../../campaigns/presentation/widgets/content_labels.dart';
import '../../domain/repositories/content_repository.dart';
import '../cubit/content_search_cubit.dart';
import 'content_thumbnail.dart';

/// Search box and results for one kind of content. Tapping a result calls
/// [onPicked] with it and the language it was found in.
class ContentSearchPanel extends StatelessWidget {
  const ContentSearchPanel({
    super.key,
    required this.kind,
    required this.onPicked,
    this.language = ContentLanguage.en,
    this.lockLanguage = false,
  });

  final ContentKind kind;
  final void Function(ContentItem item, ContentLanguage language) onPicked;
  final ContentLanguage language;

  /// Hides the language switch (when looking for one missing language).
  final bool lockLanguage;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ContentSearchCubit(
      repository: context.read<ContentRepository>(),
      kind: kind,
      language: language,
    )..start(),
    child: _SearchBody(
      kind: kind,
      onPicked: onPicked,
      lockLanguage: lockLanguage,
    ),
  );
}

const _needsAdmin = {'kitch_login_missing', 'kitch_login_rejected'};

class _SearchBody extends StatefulWidget {
  const _SearchBody({
    required this.kind,
    required this.onPicked,
    required this.lockLanguage,
  });

  final ContentKind kind;
  final void Function(ContentItem item, ContentLanguage language) onPicked;
  final bool lockLanguage;

  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ContentSearchCubit>();
    final language = context.select<ContentSearchCubit, ContentLanguage>(
      (cubit) => cubit.state.language,
    );

    final field = TextField(
      controller: _query,
      onChanged: cubit.queryChanged,
      textInputAction: TextInputAction.search,
      textDirection: language == ContentLanguage.ar
          ? TextDirection.rtl
          : TextDirection.ltr,
      maxLength: 80,
      decoration: InputDecoration(
        labelText: l10n.searchHint(widget.kind),
        prefixIcon: const Icon(Icons.search),
        counterText: '',
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.lockLanguage)
          field
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: field,
              ),
              Semantics(
                label: l10n.searchLanguage,
                child: SegmentedButton<ContentLanguage>(
                  showSelectedIcon: false,
                  segments: [
                    for (final option in ContentLanguage.values)
                      ButtonSegment(
                        value: option,
                        label: Text(l10n.languageName(option)),
                      ),
                  ],
                  selected: {language},
                  onSelectionChanged: (selection) =>
                      cubit.languageChanged(selection.first),
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),
        BlocBuilder<ContentSearchCubit, ContentSearchState>(
          builder: (context, state) => switch (state) {
            ContentSearchIdle() => _Note(
              widget.kind == ContentKind.recipe ? l10n.searchTypeMore : '',
            ),
            ContentSearchLoading() => const LinearProgressIndicator(),
            ContentSearchFailed(:final failure) => Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.contentFailure(failure),
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                // Retrying can't fix a missing or refused server login.
                if (!_needsAdmin.contains(failure.code))
                  TextButton(onPressed: cubit.retry, child: Text(l10n.retry)),
              ],
            ),
            ContentSearchLoaded(items: []) => _Note(l10n.searchNoResults),
            ContentSearchLoaded(:final items, :final query, :final language) =>
              _Results(
                kind: widget.kind,
                language: language,
                items: items,
                showPopularLabel: query.isEmpty,
                onTap: (item) => widget.onPicked(item, language),
              ),
          },
        ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => text.isEmpty
      ? const SizedBox.shrink()
      : Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textMuted),
        );
}

class _Results extends StatelessWidget {
  const _Results({
    required this.kind,
    required this.language,
    required this.items,
    required this.showPopularLabel,
    required this.onTap,
  });

  final ContentKind kind;
  final ContentLanguage language;
  final List<ContentItem> items;
  final bool showPopularLabel;
  final ValueChanged<ContentItem> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showPopularLabel)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 4),
            child: Text(
              l10n.searchPopular,
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  key: ValueKey('${item.taxonomy?.slug}-${item.id}'),
                  leading: ContentThumbnail(
                    kind: kind,
                    imageUrl: item.imageUrl,
                  ),
                  title: Text(
                    item.title,
                    textDirection: language == ContentLanguage.ar
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [
                      if (item.taxonomy case final taxonomy?)
                        l10n.taxonomyLabel(taxonomy),
                      l10n.contentId(item.id),
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onTap(item),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
