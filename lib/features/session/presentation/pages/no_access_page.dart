import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/responsive_auth_scaffold.dart';
import '../../../../l10n/app_localizations.dart';
import '../cubit/session_cubit.dart';

/// Signed in with Google, but not allowed in: either the account isn't on
/// the team list, or the access check failed.
class NoAccessPage extends StatelessWidget {
  const NoAccessPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<SessionCubit>().state;
    final (title, message) = switch (state) {
      SessionCheckFailed(:final failure) => (
        l10n.accessCheckFailedTitle,
        failure.message(l10n),
      ),
      SessionNoAccess(:final user) => (
        l10n.noAccessTitle,
        l10n.noAccessMessage(user.email),
      ),
      _ => (l10n.noAccessTitle, ''),
    };
    final cubit = context.read<SessionCubit>();

    return ResponsiveAuthScaffold(
      form: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          Text(title, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            message,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
          const SizedBox(height: 28),
          AppPrimaryButton(
            label: l10n.retry,
            icon: Icons.refresh,
            onPressed: cubit.retry,
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 50,
            ),
            child: OutlinedButton(
              onPressed: cubit.signOut,
              child: Text(l10n.useAnotherAccount),
            ),
          ),
        ],
      ),
    );
  }
}
