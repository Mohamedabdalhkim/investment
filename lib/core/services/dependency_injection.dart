import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/api_client.dart';
import '../session/session_manager.dart';
import '../../features/analytics/data/datasources/analytics_local_data_source.dart';
import '../../features/analytics/data/datasources/analytics_remote_data_source.dart';
import '../../features/analytics/data/repositories/analytics_repository_impl.dart';
import '../../features/analytics/domain/repositories/analytics_repository.dart';
import '../../features/analytics/domain/usecases/get_founder_analytics_usecase.dart';
import '../../features/analytics/domain/usecases/get_investor_analytics_usecase.dart';
import '../../features/analytics/domain/usecases/get_startup_analytics_usecase.dart';
import '../../features/analytics/presentation/bloc/analytics_bloc.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/datasources/auth_remote_data_source_impl.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/request_password_reset.dart';
import '../../features/auth/domain/usecases/sign_in.dart';
import '../../features/auth/domain/usecases/sign_out.dart';
import '../../features/auth/domain/usecases/sign_up.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/explore/data/datasources/explore_local_data_source.dart';
import '../../features/explore/data/datasources/explore_remote_data_source.dart';
import '../../features/explore/data/datasources/explore_remote_data_source_impl.dart';
import '../../features/explore/data/repositories/explore_repository_impl.dart';
import '../../features/explore/domain/repositories/explore_repository.dart';
import '../../features/explore/domain/usecases/express_interest_usecase.dart';
import '../../features/explore/domain/usecases/get_explore_data_usecase.dart';
import '../../features/explore/domain/usecases/toggle_bookmark_usecase.dart';
import '../../features/explore/domain/usecases/toggle_event_registration_usecase.dart';
import '../../features/explore/domain/usecases/toggle_follow_usecase.dart';
import '../../features/explore/presentation/bloc/explore_bloc.dart';
import '../../features/notifications/data/datasources/notifications_local_data_source.dart';
import '../../features/notifications/data/datasources/notifications_remote_data_source.dart';
import '../../features/notifications/data/datasources/notifications_remote_data_source_impl.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/notifications/data/services/push_notification_service.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/notifications/domain/usecases/get_notifications_usecase.dart';
import '../../features/notifications/domain/usecases/mark_all_notifications_as_read_usecase.dart';
import '../../features/notifications/domain/usecases/mark_notification_as_read_usecase.dart';
import '../../features/notifications/presentation/bloc/notifications_bloc.dart';
import '../../features/admin/data/datasources/admin_remote_data_source.dart';
import '../../features/admin/data/repositories/admin_repository_impl.dart';
import '../../features/admin/domain/repositories/admin_repository.dart';
import '../../features/admin/presentation/bloc/admin_bloc.dart';
import '../../features/startups/data/datasources/startups_remote_data_source.dart';
import '../../features/startups/data/repositories/startups_repository_impl.dart';
import '../../features/startups/domain/repositories/startups_repository.dart';
import '../../features/startups/presentation/bloc/startups_bloc.dart';
import '../../features/matching/data/datasources/matching_remote_data_source.dart';
import '../../features/matching/data/datasources/matching_remote_data_source_impl.dart';
import '../../features/matching/data/repositories/matching_repository_impl.dart';
import '../../features/matching/domain/repositories/matching_repository.dart';
import '../../features/matching/domain/usecases/create_matching.dart';
import '../../features/matching/domain/usecases/get_matching.dart';
import '../../features/matching/domain/usecases/update_matching.dart';
import '../../features/matching/presentation/bloc/matching_bloc.dart';

final GetIt sl = GetIt.instance;

Future<void> resetDependencies() async {
  await sl.reset();
}

Future<void> configureDependencies({
  SharedPreferences? preferences,
  bool useMockAuth = false,
}) async {
  if (sl.isRegistered<AuthBloc>()) return;

  final prefs = preferences ?? await SharedPreferences.getInstance();
  if (!sl.isRegistered<SharedPreferences>()) {
    sl.registerSingleton<SharedPreferences>(prefs);
  }

  if (!sl.isRegistered<SessionManager>()) {
    sl.registerLazySingleton<SessionManager>(
      () => SessionManager(sl<SharedPreferences>()),
    );
  }

  if (!sl.isRegistered<ApiClient>()) {
    sl.registerLazySingleton<ApiClient>(
      () => ApiClient(sessionManager: sl<SessionManager>()),
    );
  }

  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => useMockAuth
        ? FakeAuthRemoteDataSource()
        : AuthRemoteDataSourceImpl(
            apiClient: sl<ApiClient>(),
            sessionManager: sl<SessionManager>(),
          ),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl<AuthRemoteDataSource>()),
  );

  sl.registerFactory<SignIn>(() => SignIn(sl<AuthRepository>()));
  sl.registerFactory<SignUp>(() => SignUp(sl<AuthRepository>()));
  sl.registerFactory<RequestPasswordReset>(
    () => RequestPasswordReset(sl<AuthRepository>()),
  );
  sl.registerFactory<SignOut>(() => SignOut(sl<AuthRepository>()));

  sl.registerFactory<AuthBloc>(
    () => AuthBloc(
      signIn: sl<SignIn>(),
      signUp: sl<SignUp>(),
      requestPasswordReset: sl<RequestPasswordReset>(),
      signOut: sl<SignOut>(),
      sessionManager: sl<SessionManager>(),
    ),
  );

  // Explore Feature Dependencies
  sl.registerLazySingleton<ExploreLocalDataSource>(
    () => ExploreLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<ExploreRemoteDataSource>(
    () => ExploreRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<ExploreRepository>(
    () => ExploreRepositoryImpl(
      sl<ExploreLocalDataSource>(),
      remoteDataSource: sl<ExploreRemoteDataSource>(),
    ),
  );

  sl.registerFactory<GetExploreDataUseCase>(
    () => GetExploreDataUseCase(sl<ExploreRepository>()),
  );
  sl.registerFactory<ToggleBookmarkUseCase>(
    () => ToggleBookmarkUseCase(sl<ExploreRepository>()),
  );
  sl.registerFactory<ExpressInterestUseCase>(
    () => ExpressInterestUseCase(sl<ExploreRepository>()),
  );
  sl.registerFactory<ToggleEventRegistrationUseCase>(
    () => ToggleEventRegistrationUseCase(sl<ExploreRepository>()),
  );
  sl.registerFactory<ToggleFollowUseCase>(
    () => ToggleFollowUseCase(sl<ExploreRepository>()),
  );

  sl.registerLazySingleton<ExploreBloc>(
    () => ExploreBloc(
      getExploreDataUseCase: sl<GetExploreDataUseCase>(),
      toggleBookmarkUseCase: sl<ToggleBookmarkUseCase>(),
      expressInterestUseCase: sl<ExpressInterestUseCase>(),
      toggleEventRegistrationUseCase: sl<ToggleEventRegistrationUseCase>(),
      toggleFollowUseCase: sl<ToggleFollowUseCase>(),
    ),
  );

  // Notifications Feature Dependencies (Prepared for Backend and FCM)
  sl.registerLazySingleton<PushNotificationService>(
    () => PushNotificationServiceImpl(),
  );
  sl.registerLazySingleton<NotificationsLocalDataSource>(
    () => NotificationsLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<NotificationsRemoteDataSource>(
    () => NotificationsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(
      remoteDataSource: sl<NotificationsRemoteDataSource>(),
      localDataSource: sl<NotificationsLocalDataSource>(),
    ),
  );

  sl.registerFactory<GetNotificationsUseCase>(
    () => GetNotificationsUseCase(sl<NotificationsRepository>()),
  );
  sl.registerFactory<MarkNotificationAsReadUseCase>(
    () => MarkNotificationAsReadUseCase(sl<NotificationsRepository>()),
  );
  sl.registerFactory<MarkAllNotificationsAsReadUseCase>(
    () => MarkAllNotificationsAsReadUseCase(sl<NotificationsRepository>()),
  );

  sl.registerLazySingleton<NotificationsBloc>(
    () => NotificationsBloc(
      getNotificationsUseCase: sl<GetNotificationsUseCase>(),
      markNotificationAsReadUseCase: sl<MarkNotificationAsReadUseCase>(),
      markAllNotificationsAsReadUseCase:
          sl<MarkAllNotificationsAsReadUseCase>(),
      pushNotificationService: sl<PushNotificationService>(),
    ),
  );

  // Matching Feature Dependencies
  sl.registerLazySingleton<MatchingRemoteDataSource>(
    () => MatchingRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<MatchingRepository>(
    () => MatchingRepositoryImpl(sl<MatchingRemoteDataSource>()),
  );
  sl.registerFactory<GetRecommendationsUseCase>(
    () => GetRecommendationsUseCase(sl<MatchingRepository>()),
  );
  sl.registerFactory<ExpressMatchingInterestUseCase>(
    () => ExpressMatchingInterestUseCase(sl<MatchingRepository>()),
  );
  sl.registerFactory<GetMatchesUseCase>(
    () => GetMatchesUseCase(sl<MatchingRepository>()),
  );
  sl.registerFactory<MatchingBloc>(
    () => MatchingBloc(
      getRecommendationsUseCase: sl<GetRecommendationsUseCase>(),
      expressMatchingInterestUseCase: sl<ExpressMatchingInterestUseCase>(),
      getMatchesUseCase: sl<GetMatchesUseCase>(),
    ),
  );
  // Analytics Feature Dependencies
  sl.registerLazySingleton<AnalyticsLocalDataSource>(
    () => AnalyticsLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<AnalyticsRemoteDataSource>(
    () => AnalyticsRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
  );
  sl.registerLazySingleton<AnalyticsRepository>(
    () => AnalyticsRepositoryImpl(
      sl<AnalyticsLocalDataSource>(),
      sl<AnalyticsRemoteDataSource>(),
    ),
  );

  sl.registerFactory<GetFounderAnalyticsUseCase>(
    () => GetFounderAnalyticsUseCase(sl<AnalyticsRepository>()),
  );
  sl.registerFactory<GetStartupAnalyticsUseCase>(
    () => GetStartupAnalyticsUseCase(sl<AnalyticsRepository>()),
  );
  sl.registerFactory<GetInvestorAnalyticsUseCase>(
    () => GetInvestorAnalyticsUseCase(sl<AnalyticsRepository>()),
  );

  sl.registerFactory<AnalyticsBloc>(
    () => AnalyticsBloc(
      getFounderAnalyticsUseCase: sl<GetFounderAnalyticsUseCase>(),
      getStartupAnalyticsUseCase: sl<GetStartupAnalyticsUseCase>(),
      getInvestorAnalyticsUseCase: sl<GetInvestorAnalyticsUseCase>(),
    ),
  );

  // Startups Feature Dependencies (Dev 2 Real Backend Persistence)
  sl.registerLazySingleton<StartupsDataSource>(
    () => StartupsRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
  );
  sl.registerLazySingleton<StartupsRepository>(
    () => StartupsRepositoryImpl(dataSource: sl<StartupsDataSource>()),
  );
  sl.registerFactory<StartupsBloc>(
    () => StartupsBloc(repository: sl<StartupsRepository>()),
  );

  // Admin & Verification Review Feature Dependencies (Phase 6)
  sl.registerLazySingleton<AdminRemoteDataSource>(
    () => AdminRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
  );
  sl.registerLazySingleton<AdminRepository>(
    () => AdminRepositoryImpl(remoteDataSource: sl<AdminRemoteDataSource>()),
  );
  sl.registerFactory<AdminBloc>(
    () => AdminBloc(repository: sl<AdminRepository>()),
  );
}
