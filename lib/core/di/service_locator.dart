import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/campaigns/data/repositories/campaign_repositories_impl.dart';
import '../../features/campaigns/data/sources/campaign_remote_source.dart';
import '../../features/campaigns/domain/repositories/campaign_repositories.dart';
import '../../features/compose/data/repositories/content_repository_impl.dart';
import '../../features/compose/data/sources/content_remote_source.dart';
import '../../features/compose/domain/repositories/content_repository.dart';
import '../../features/session/data/repositories/firebase_auth_repository.dart';
import '../../features/session/data/repositories/member_repository_impl.dart';
import '../../features/session/data/sources/member_remote_source.dart';
import '../../features/session/domain/repositories/auth_repository.dart';
import '../../features/session/domain/repositories/member_repository.dart';
import '../../features/session/presentation/cubit/session_cubit.dart';
import '../config/app_config.dart';
import '../locale/language_store.dart';
import '../locale/locale_cubit.dart';
import '../network/api_client.dart';
import '../router/app_router.dart';

/// The app's service locator (same pattern as Kitch Cooks Admin).
///
/// Only the composition root and page-level `BlocProvider.create` read it;
/// cubits, repositories and sources get their dependencies by constructor.
final GetIt sl = GetIt.instance;

/// Registers everything once, before `runApp`.
void configureDependencies({
  required AppConfig config,
  required SharedPreferences prefs,
  required FirebaseAuth firebaseAuth,
}) {
  final auth = FirebaseAuthRepository(firebaseAuth);
  final api = ApiClient(baseUrl: config.apiBaseUrl, idToken: auth.idToken);
  final members = MemberRepositoryImpl(MemberRemoteSource(api));
  final session = SessionCubit(auth: auth, members: members);

  sl
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<ApiClient>(api)
    ..registerSingleton<AuthRepository>(auth)
    ..registerSingleton<MemberRepository>(members)
    ..registerSingleton<ContentRepository>(
      ContentRepositoryImpl(ContentRemoteSource(api)),
    )
    ..registerSingleton<CampaignRepository>(
      CampaignRepositoryImpl(CampaignRemoteSource(api)),
      dispose: (repository) => (repository as CampaignRepositoryImpl).dispose(),
    )
    ..registerSingleton<TemplateRepository>(
      TemplateRepositoryImpl(TemplateRemoteSource(api)),
      dispose: (repository) => (repository as TemplateRepositoryImpl).dispose(),
    )
    ..registerSingleton<TeamRepository>(
      TeamRepositoryImpl(TeamRemoteSource(api)),
    )
    ..registerSingleton<LocaleCubit>(
      LocaleCubit(SharedPreferencesLanguageStore(prefs)),
    )
    ..registerSingleton<SessionCubit>(session)
    ..registerSingleton<GoRouter>(
      createAppRouter(
        session,
        environmentBadge: config.isProduction ? null : config.environment,
      ),
    );
}
