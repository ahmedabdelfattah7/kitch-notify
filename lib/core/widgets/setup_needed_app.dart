import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Shown instead of the app when the build has no Firebase config, so a
/// misconfigured deploy says what's wrong instead of crashing on start.
class SetupNeededApp extends StatelessWidget {
  const SetupNeededApp({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) => _StartupMessageApp(
    icon: Icons.build_circle_outlined,
    title: (l10n) => l10n.setupNeededTitle,
    message: (l10n) => l10n.setupNeededMessage(config.environment),
  );
}

/// Shown instead of the app when starting it failed (Firebase blocked by an
/// extension or a network filter, storage unavailable), so the tab doesn't
/// stay blank.
class StartupFailedApp extends StatelessWidget {
  const StartupFailedApp({super.key});

  @override
  Widget build(BuildContext context) => _StartupMessageApp(
    icon: Icons.error_outline,
    title: (l10n) => l10n.startupFailedTitle,
    message: (l10n) => l10n.startupFailedMessage,
  );
}

class _StartupMessageApp extends StatelessWidget {
  const _StartupMessageApp({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appThemeFor('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          final theme = Theme.of(context);
          return Scaffold(
            backgroundColor: AppColors.surface,
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 48, color: AppColors.warning),
                      const SizedBox(height: 16),
                      Text(
                        title(l10n),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message(l10n),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
