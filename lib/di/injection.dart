import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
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
import '../core/storage/storage_service.dart';
import '../features/auth/data/datasources/auth_remote_data_source.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/home/data/datasources/home_remote_data_source.dart';
import '../features/home/data/repositories/home_repository_impl.dart';
import '../features/home/domain/repositories/home_repository.dart';
import '../features/home/presentation/bloc/home_bloc.dart';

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
