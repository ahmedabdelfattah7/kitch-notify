import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Shows an error snackbar in the app's style.
void showErrorSnackbar(BuildContext context, String message) =>
    _showSnackbar(context, message, AppColors.error, Icons.error_outline);

/// Shows a success snackbar in the app's style.
void showSuccessSnackbar(BuildContext context, String message) => _showSnackbar(
  context,
  message,
  AppColors.success,
  Icons.check_circle_outline,
);

void _showSnackbar(
  BuildContext context,
  String message,
  Color color,
  IconData icon,
) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.white,
        elevation: 4,
        // One short line: bounded on wide windows, a gutter on narrow ones.
        width: math.min(480, MediaQuery.sizeOf(context).width - 32),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        content: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
