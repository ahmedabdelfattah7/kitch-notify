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
                      const Icon(
                        Icons.build_circle_outlined,
                        size: 48,
                        color: AppColors.warning,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.setupNeededTitle,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.setupNeededMessage(config.environment),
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
