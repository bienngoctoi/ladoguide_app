import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../core/network/datasources/tracking_remote_data_source.dart';
import '../core/network/auth_event_bus.dart';
import '../core/network/dio_client.dart';
import '../core/network/interceptors/auth_interceptor.dart';
import '../core/network/interceptors/error_interceptor.dart';
import '../core/services/auth_flow_coordinator.dart';
import '../core/services/bottom_sheet_service.dart';
import '../core/services/connectivity_service.dart';
import '../core/services/dialog_service.dart';
import '../core/services/location_service.dart';
import '../core/services/navigation_service.dart';
import '../core/services/network_service.dart';
import '../core/services/permission_service.dart';
import '../core/services/toast_service.dart';
import '../core/services/tracking_service.dart';
import '../core/storage/storage_service.dart';
import '../features/auth/data/datasources/auth_remote_data_source.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/home/data/datasources/home_remote_data_source.dart';
import '../features/home/data/repositories/home_repository_impl.dart';
import '../features/home/domain/repositories/home_repository.dart';
import '../features/home/presentation/bloc/home_bloc.dart';
import '../features/home/data/datasources/discovery_remote_data_source.dart';
import '../features/home/data/repositories/discovery_repository_impl.dart';
import '../features/home/domain/repositories/discovery_repository.dart';
import '../features/home/presentation/bloc/discovery_bloc.dart';

import '../features/profile/data/datasources/account_remote_data_source.dart';
import '../features/profile/data/repositories/account_repository_impl.dart';
import '../features/profile/domain/repositories/account_repository.dart';
import '../features/profile/presentation/bloc/profile_bloc.dart';
import '../features/profile/presentation/bloc/profile_action_bloc.dart';
import '../features/profile/presentation/bloc/profile_collection_bloc.dart';
import '../features/profile/presentation/bloc/profile_query_bloc.dart';
import '../features/catalog/data/datasources/catalog_remote_data_source.dart';
import '../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../features/catalog/domain/repositories/catalog_repository.dart';
import '../features/trips/data/datasources/trips_remote_data_source.dart';
import '../features/trips/data/repositories/trips_repository_impl.dart';
import '../features/trips/domain/repositories/trips_repository.dart';
import '../features/trips/presentation/bloc/trips_bloc.dart';
import '../features/trips/presentation/bloc/trip_detail_bloc.dart';
import '../features/explore/data/datasources/explore_remote_data_source.dart';
import '../features/explore/data/repositories/explore_repository_impl.dart';
import '../features/explore/domain/repositories/explore_repository.dart';
import '../features/explore/presentation/bloc/explore_bloc.dart';
import '../features/profile/data/datasources/account_preferences_local_data_source.dart';
import '../features/profile/data/repositories/account_preferences_repository_impl.dart';
import '../features/profile/domain/repositories/account_preferences_repository.dart';

final sl = GetIt.instance;

Future<void> configureDependencies() async {
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton(() => sharedPreferences);
  sl.registerLazySingleton(() => const FlutterSecureStorage());
  sl.registerLazySingleton(
    () => StorageService(secureStorage: sl(), sharedPreferences: sl()),
  );

  sl.registerLazySingleton(AuthEventBus.new);
  sl.registerLazySingleton(NavigationService.new);
  sl.registerLazySingleton(() => BottomSheetService(sl()));
  sl.registerLazySingleton(() => DialogService(sl()));
  sl.registerLazySingleton(() => ToastService(sl()));
  sl.registerLazySingleton(PermissionService.new);
  sl.registerLazySingleton(LocationService.new);
  sl.registerLazySingleton(ConnectivityService.new);

  sl.registerLazySingleton<Dio>(
    () => Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: AppConstants.connectTimeout,
        receiveTimeout: AppConstants.receiveTimeout,
        responseType: ResponseType.json,
        headers: {
          Headers.contentTypeHeader: Headers.jsonContentType,
          Headers.acceptHeader: Headers.jsonContentType,
        },
      ),
    ),
  );
  sl.registerLazySingleton(() => AuthInterceptor(sl()));
  sl.registerLazySingleton(() => ErrorInterceptor(sl()));
  sl.registerLazySingleton(
    () => DioClient(dio: sl(), authInterceptor: sl(), errorInterceptor: sl()),
  );
  sl.registerLazySingleton(() => NetworkService(sl()));
  sl.registerLazySingleton(() => TrackingRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton(() => TrackingService(sl(), sl()));

  sl.registerLazySingleton(() => AuthRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton(() => AuthRepositoryImpl(sl(), sl()));
  sl.registerLazySingleton<AuthRepository>(() => sl<AuthRepositoryImpl>());
  sl.registerLazySingleton(() => HomeRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton(() => HomeRepositoryImpl(sl()));
  sl.registerLazySingleton<HomeRepository>(() => sl<HomeRepositoryImpl>());

  sl.registerSingleton(
    AuthBloc(sl<AuthRepository>()),
    dispose: (bloc) => bloc.close(),
  );
  sl.registerFactory(() => HomeBloc(sl<HomeRepository>()));
  sl.registerLazySingleton(
    () => DiscoveryRemoteDataSource(sl<DioClient>().dio),
  );
  sl.registerLazySingleton(() => DiscoveryRepositoryImpl(sl(), sl(), sl()));
  sl.registerLazySingleton<DiscoveryRepository>(
    () => sl<DiscoveryRepositoryImpl>(),
  );
  sl.registerFactory(() => DiscoveryBloc(sl<DiscoveryRepository>()));

  sl.registerLazySingleton(() => AccountRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton(() => AccountRepositoryImpl(sl()));
  sl.registerLazySingleton<AccountRepository>(
    () => sl<AccountRepositoryImpl>(),
  );
  sl.registerFactory(() => ProfileBloc(sl<AccountRepository>()));
  sl.registerFactory(() => ProfileActionBloc(sl<AccountRepository>()));
  sl.registerFactory(() => ProfileCollectionBloc(sl<AccountRepository>()));
  sl.registerFactory(() => ProfileQueryBloc(sl<AccountRepository>()));
  sl.registerLazySingleton(() => CatalogRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton(() => CatalogRepositoryImpl(sl()));
  sl.registerLazySingleton<CatalogRepository>(
    () => sl<CatalogRepositoryImpl>(),
  );
  sl.registerLazySingleton(() => TripsRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton(() => TripsRepositoryImpl(sl()));
  sl.registerLazySingleton<TripsRepository>(() => sl<TripsRepositoryImpl>());
  sl.registerFactory(() => TripsBloc(sl<TripsRepository>()));
  sl.registerFactory(
    () => TripDetailBloc(
      sl<TripsRepository>(),
      sl<AccountRepository>(),
      sl<AuthBloc>(),
    ),
  );
  sl.registerLazySingleton(() => ExploreRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton(() => ExploreRepositoryImpl(sl()));
  sl.registerLazySingleton<ExploreRepository>(
    () => sl<ExploreRepositoryImpl>(),
  );
  sl.registerFactory(() => ExploreBloc(sl<ExploreRepository>()));
  sl.registerLazySingleton(() => AccountPreferencesLocalDataSource(sl()));
  sl.registerLazySingleton(() => AccountPreferencesRepositoryImpl(sl()));
  sl.registerLazySingleton<AccountPreferencesRepository>(
    () => sl<AccountPreferencesRepositoryImpl>(),
  );

  sl.registerSingleton(
    AuthFlowCoordinator(
      authEventBus: sl(),
      authBloc: sl(),
      bottomSheetService: sl(),
      networkService: sl(),
      authRepository: sl<AuthRepository>(),
    ),
  );
}
