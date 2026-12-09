import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../campaigns/domain/entities/content_item.dart';
import '../../../campaigns/presentation/widgets/content_labels.dart';

/// A small square picture of a recipe or chef, or the kind's icon.
class ContentThumbnail extends StatelessWidget {
  const ContentThumbnail({
    super.key,
    required this.kind,
    this.imageUrl,
    this.size = 44,
  });

  final ContentKind kind;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(contentIcon(kind), color: AppColors.primary, size: size / 2),
    );
    final url = imageUrl;
    if (url == null) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image(
        // gokitch.com images don't allow cross-origin reads, so on the web
        // they are shown with an <img> element (allowed by img-src https:).
        // perf-ignore: PERF-004 already 150x150 crops; ResizeImage can't wrap the <img> fallback
        image: NetworkImage(
          url,
          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        ),
        width: size,
        height: size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
