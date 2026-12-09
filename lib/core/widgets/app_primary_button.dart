import 'package:material_ui/material_ui.dart';

import 'hover_scale.dart';

/// A full-width primary action button with an inline loading state and a subtle
/// hover scale (web). Disabled automatically while [isLoading].
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final enabled = !isLoading && onPressed != null;
    return HoverScale(
      enabled: enabled,
      child: SizedBox(
        width: width ?? double.infinity,
        // A minimum, not a fixed height, so large text sizes aren't clipped.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: ElevatedButton(
            onPressed: enabled ? onPressed : null,
            child: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    // Keeps the button's name while busy.
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                      semanticsLabel: label,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 18),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
