import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/util/text_direction.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/compose_validation.dart';
import '../cubit/compose_cubit.dart';
import 'section_card.dart';

/// Title, message and optional image. The controllers belong to the
/// compose view; every edit is mirrored into [ComposeCubit].
class MessageCard extends StatelessWidget {
  const MessageCard({
    super.key,
    required this.title,
    required this.body,
    required this.imageUrl,
  });

  final TextEditingController title;
  final TextEditingController body;
  final TextEditingController imageUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ComposeCubit>();
    final state = context.watch<ComposeCubit>().state;
    final show = state.showErrors;

    return SectionCard(
      icon: Icons.short_text,
      title: l10n.messageTitle,
      subtitle: l10n.messageSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Typed text runs in its own direction (English in the Arabic UI
          // and the other way round); empty fields follow the UI.
          TextField(
            controller: title,
            onChanged: cubit.setTitle,
            textDirection: textDirectionOf(state.title),
            maxLength: titleMaxLength,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.fieldTitle,
              hintText: l10n.fieldTitleHint,
              counterText: '',
              errorText: show ? _textError(l10n, state.titleError) : null,
            ),
          ),
          _Counter(
            length: state.title.trim().length,
            softLimit: titleSoftLimit,
            warning: l10n.titleLongWarning,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: body,
            onChanged: cubit.setBody,
            textDirection: textDirectionOf(state.body),
            minLines: 3,
            maxLines: 8,
            maxLength: bodyMaxLength,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              labelText: l10n.fieldBody,
              hintText: l10n.fieldBodyHint,
              alignLabelWithHint: true,
              counterText: '',
              errorText: show ? _textError(l10n, state.bodyError) : null,
            ),
          ),
          _Counter(
            length: state.body.trim().length,
            softLimit: bodySoftLimit,
            warning: l10n.bodyLongWarning,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: imageUrl,
            onChanged: cubit.setImageUrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            // A URL is Latin-only: keep it (and its hint) left to right.
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: l10n.fieldImage,
              hintText: 'https://',
              hintTextDirection: TextDirection.ltr,
              helperText: l10n.fieldImageHelp,
              helperMaxLines: 2,
              errorText: switch (state.imageUrlError) {
                ImageUrlError.notHttps => l10n.imageNotHttps,
                ImageUrlError.tooLong => l10n.imageTooLong,
                null => null,
              },
            ),
          ),
        ],
      ),
    );
  }

  String? _textError(AppLocalizations l10n, TextError? error) =>
      switch (error) {
        TextError.empty => l10n.fieldRequired,
        TextError.tooLong => l10n.fieldTooLong,
        null => null,
      };
}

/// "23 / 65", turning amber past the soft limit with a short warning.
class _Counter extends StatelessWidget {
  const _Counter({
    required this.length,
    required this.softLimit,
    required this.warning,
  });

  final int length;
  final int softLimit;
  final String warning;

  @override
  Widget build(BuildContext context) {
    final over = length > softLimit;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: over ? AppColors.warningText : AppColors.textMuted);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 4, start: 4, end: 4),
      child: Row(
        children: [
          Expanded(child: Text(over ? warning : '', style: style)),
          Text('$length / $softLimit', style: style),
        ],
      ),
    );
  }
}
