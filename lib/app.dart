import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/locale/locale_cubit.dart';
import 'core/theme/app_theme.dart';
import 'features/campaigns/domain/repositories/campaign_repositories.dart';
import 'features/compose/domain/repositories/content_repository.dart';
import 'features/session/presentation/cubit/session_cubit.dart';
import 'l10n/app_localizations.dart';

/// Root widget: provides the app-wide cubits and rebuilds the theme and
/// text direction when the language changes.
class KitchNotifyApp extends StatelessWidget {
  const KitchNotifyApp({
    super.key,
    required this.router,
    required this.session,
    required this.locale,
    required this.content,
    required this.campaigns,
    required this.templates,
    required this.team,
  });

  final GoRouter router;
  final SessionCubit session;
  final LocaleCubit locale;
  final ContentRepository content;
  final CampaignRepository campaigns;
  final TemplateRepository templates;
  final TeamRepository team;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ContentRepository>.value(value: content),
        RepositoryProvider<CampaignRepository>.value(value: campaigns),
        RepositoryProvider<TemplateRepository>.value(value: templates),
        RepositoryProvider<TeamRepository>.value(value: team),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: session),
          BlocProvider.value(value: locale),
        ],
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (context, locale) => MaterialApp.router(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: appThemeFor(locale.languageCode),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            routerConfig: router,
          ),
        ),
      ),
    );
  }
}
