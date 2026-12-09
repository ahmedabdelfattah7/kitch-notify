import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/util/text_direction.dart';
import '../../../../l10n/app_localizations.dart';

enum _Platform { android, ios }

/// Roughly how the notification looks on a phone, as the sender types.
/// iOS shows no image: the Kitch app has no notification service extension.
class NotificationPreview extends StatefulWidget {
  const NotificationPreview({
    super.key,
    required this.title,
    required this.body,
    this.imageUrl,
  });

  final String title;
  final String body;
  final String? imageUrl;

  @override
  State<NotificationPreview> createState() => _NotificationPreviewState();
}

class _NotificationPreviewState extends State<NotificationPreview> {
  _Platform _platform = _Platform.android;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final title = widget.title.trim().isEmpty
        ? l10n.previewTitlePlaceholder
        : widget.title.trim();
    final body = widget.body.trim().isEmpty
        ? l10n.previewBodyPlaceholder
        : widget.body.trim();
    final image = _platform == _Platform.android ? widget.imageUrl : null;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.smartphone, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.previewTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SegmentedButton<_Platform>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: _Platform.android,
                  label: Text(l10n.platformAndroid),
                ),
                ButtonSegment(
                  value: _Platform.ios,
                  label: Text(l10n.platformIos),
                ),
              ],
              selected: {_platform},
              onSelectionChanged: (selection) =>
                  setState(() => _platform = selection.first),
            ),
            const SizedBox(height: 16),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF3B2A1A), Color(0xFF7A4A28)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 36),
                child: _Bubble(
                  title: title,
                  body: body,
                  imageUrl: image,
                  ios: _platform == _Platform.ios,
                  placeholder: widget.title.trim().isEmpty,
                ),
              ),
            ),
            if (_platform == _Platform.ios && widget.imageUrl != null) ...[
              const SizedBox(height: 12),
              Text(
                l10n.previewNoImageOnIos,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.title,
    required this.body,
    required this.imageUrl,
    required this.ios,
    required this.placeholder,
  });

  final String title;
  final String body;
  final String? imageUrl;
  final bool ios;
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final textColor = placeholder ? AppColors.textMuted : AppColors.textPrimary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: ios ? 0.92 : 1),
        borderRadius: BorderRadius.circular(ios ? 18 : 14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    'K',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.brandName,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  l10n.previewNow,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Full width, in the text's own direction, as phones show it.
            SizedBox(
              width: double.infinity,
              child: Text(
                title,
                textDirection: textDirectionOf(title),
                maxLines: ios ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(color: textColor),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              width: double.infinity,
              child: Text(
                body,
                textDirection: textDirectionOf(body),
                maxLines: ios ? 4 : 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: textColor),
              ),
            ),
            if (imageUrl case final String url) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AspectRatio(
                  aspectRatio: 2,
                  // perf-ignore: PERF-004 one preview image; the sender's own URL
                  child: Image.network(
                    url,
                    // The image field above already says what it is.
                    excludeFromSemantics: true,
                    fit: BoxFit.cover,
                    webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                    errorBuilder: (context, error, stack) => ColoredBox(
                      color: AppColors.surface,
                      child: Center(
                        child: Text(
                          l10n.previewImageFailed,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
