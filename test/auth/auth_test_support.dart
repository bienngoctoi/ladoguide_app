import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ladoguide_app/core/network/auth_event_bus.dart';
import 'package:ladoguide_app/core/network/dio_client.dart';
import 'package:ladoguide_app/core/network/interceptors/auth_interceptor.dart';
import 'package:ladoguide_app/core/network/interceptors/error_interceptor.dart';
import 'package:ladoguide_app/core/services/auth_flow_coordinator.dart';
import 'package:ladoguide_app/core/services/bottom_sheet_service.dart';
import 'package:ladoguide_app/core/services/navigation_service.dart';
import 'package:ladoguide_app/core/services/network_service.dart';
import 'package:ladoguide_app/core/storage/storage_service.dart';
import 'package:ladoguide_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ladoguide_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:ladoguide_app/features/auth/presentation/bloc/auth_bloc.dart';

ResponseBody jsonResponse(int status, Object payload) =>
    ResponseBody.fromString(
      jsonEncode(payload),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
ResponseBody unauthorized() =>
    jsonResponse(401, {'success': false, 'message': 'Unauthorized'});
ResponseBody tokens({String access = 'new-access'}) => jsonResponse(200, {
  'success': true,
  'data': {
    'access_token': access,
    'refresh_token': 'new-refresh',
    'token_type': 'Bearer',
  },
});
ResponseBody ok() => jsonResponse(200, {
  'success': true,
  'data': {'ok': true},
});

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handle);
  final FutureOr<ResponseBody> Function(RequestOptions options, int attempt)
  handle;
  final counts = <String, int>{};
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final attempt = counts.update(
      options.path,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
    return handle(options, attempt);
  }

  @override
  void close({bool force = false}) {}
}

class MemoryStorage extends StorageService {
  MemoryStorage(
    SharedPreferences preferences, {
    this.access = 'expired-access',
    this.refresh = 'old-refresh',
  }) : super(
         secureStorage: const FlutterSecureStorage(),
         sharedPreferences: preferences,
       );
  String? access;
  String? refresh;
  bool failRead = false;
  bool failSave = false;
  bool failClear = false;
  @override
  Future<String?> getAccessToken() async {
    if (failRead) throw StateError('Storage unavailable');
    return access;
  }

  @override
  Future<String?> getRefreshToken() async {
    if (failRead) throw StateError('Storage unavailable');
    return refresh;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    access = accessToken;
    if (failSave) throw StateError('Second storage write failed');
    refresh = refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    if (failClear) throw StateError('Storage unavailable');
    access = null;
    refresh = null;
  }
}

class FakeLoginSheet extends BottomSheetService {
  FakeLoginSheet() : super(NavigationService());
  int calls = 0;
  Future<void> Function()? onShow;
  @override
  Future<void> showLoginBottomSheet() async {
    calls++;
    await onShow?.call();
  }
}

class AuthFixture {
  AuthFixture._(
    this.adapter,
    this.storage,
    this.bus,
    this.dio,
    this.network,
    this.repository,
    this.bloc,
    this.sheet,
    this.coordinator,
  );
  final FakeAdapter adapter;
  final MemoryStorage storage;
  final AuthEventBus bus;
  final Dio dio;
  final NetworkService network;
  final AuthRepositoryImpl repository;
  final AuthBloc bloc;
  final FakeLoginSheet sheet;
  final AuthFlowCoordinator coordinator;

  static Future<AuthFixture> create(
    FakeAdapter adapter, {
    bool startCoordinator = true,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final storage = MemoryStorage(preferences);
    final bus = AuthEventBus();
    final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid/api'));
    dio.httpClientAdapter = adapter;
    final client = DioClient(
      dio: dio,
      authInterceptor: AuthInterceptor(storage),
      errorInterceptor: ErrorInterceptor(bus),
    );
    dio.interceptors.removeWhere(
      (interceptor) =>
          interceptor is! AuthInterceptor && interceptor is! ErrorInterceptor,
    );
    final network = NetworkService(client);
    final repository = AuthRepositoryImpl(
      AuthRemoteDataSource(client.dio),
      storage,
    );
    final bloc = AuthBloc(repository);
    final sheet = FakeLoginSheet();
    final coordinator = AuthFlowCoordinator(
      authEventBus: bus,
      authBloc: bloc,
      bottomSheetService: sheet,
      networkService: network,
      authRepository: repository,
    );
    if (startCoordinator) coordinator.start();
    final fixture = AuthFixture._(
      adapter,
      storage,
      bus,
      dio,
      network,
      repository,
      bloc,
      sheet,
      coordinator,
    );
    addTearDown(fixture.dispose);
    return fixture;
  }

  Future<void> dispose() async {
    coordinator.dispose();
    bus.dispose();
    dio.close(force: true);
    if (!bloc.isClosed) await bloc.close();
  }
}

Future<T> settles<T>(Future<T> future) =>
    future.timeout(const Duration(seconds: 2));
