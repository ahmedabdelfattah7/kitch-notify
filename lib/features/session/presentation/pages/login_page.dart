import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/error/failure_message.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/responsive_auth_scaffold.dart';
import '../../../../l10n/app_localizations.dart';
import '../cubit/login_cubit.dart';

/// Google sign-in. There is no password form: only Google accounts on the
/// team list can use the dashboard.
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginCubit(sl()),
      child: const ResponsiveAuthScaffold(form: _LoginForm()),
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<LoginCubit, LoginState>(
      listenWhen: (_, current) => current is LoginFailed,
      listener: (context, state) {
        if (state case LoginFailed(:final failure)) {
          showErrorSnackbar(context, failure.message(l10n));
        }
      },
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.loginTitle, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            l10n.loginSubtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          AppPrimaryButton(
            label: l10n.signInWithGoogle,
            icon: Icons.login,
            isLoading: state is LoginInProgress,
            onPressed: context.read<LoginCubit>().signInWithGoogle,
          ),
        ],
      ),
    );
  }
}
