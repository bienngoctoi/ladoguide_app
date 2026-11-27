import 'dart:async';

import 'package:dio/dio.dart';

import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../network/auth_event_bus.dart';
import 'bottom_sheet_service.dart';
import 'network_service.dart';

class AuthFlowCoordinator {
  AuthFlowCoordinator({
    required AuthEventBus authEventBus,
    required AuthBloc authBloc,
    required BottomSheetService bottomSheetService,
    required NetworkService networkService,
    required AuthRepository authRepository,
  }) : _authEventBus = authEventBus,
       _authBloc = authBloc,
       _bottomSheetService = bottomSheetService,
       _networkService = networkService,
       _authRepository = authRepository;

  final AuthEventBus _authEventBus;
  final AuthBloc _authBloc;
  final BottomSheetService _bottomSheetService;
  final NetworkService _networkService;
  final AuthRepository _authRepository;
  StreamSubscription<PendingRequest>? _subscription;
  Future<bool>? _recovery;
  final _pending = <PendingRequest>{};
  bool _disposed = false;
  bool _hasRecovered = false;
  String? _recoveredFromAuthorization;

  void start() {
    if (_disposed || _subscription != null) return;
    _subscription = _authEventBus.onUnauthorized.listen(_onUnauthorized);
  }

  Future<bool> _recoverSession(String? authorization) async {
    final running = _recovery;
    if (running != null) return running;
    // An old response can arrive after the shared refresh has completed.
    if (_hasRecovered &&
        _recoveredFromAuthorization == authorization &&
        await _authRepository.isLoggedIn()) {
      return true;
    }
    // Recheck after the storage await above; another request may have started it.
    final latest = _recovery;
    if (latest != null) return latest;
    final recovery = _performRecovery();
    _recovery = recovery;
    try {
      final recovered = await recovery;
      _hasRecovered = recovered;
      _recoveredFromAuthorization = authorization;
      return recovered;
    } finally {
      if (identical(_recovery, recovery)) _recovery = null;
    }
  }

  Future<bool> _performRecovery() async {
    if (_disposed) return false;
    var refreshed = false;
    try {
      refreshed = await _authRepository.refreshToken();
    } on SessionChangedException {
      // A logout or newer login superseded this recovery attempt.
      return false;
    } catch (_) {
      // Refresh/auth endpoints bypass recovery, so failures reach here promptly.
    }
    if (_disposed) return false;
    if (refreshed) return _authBloc.restoreSession();

    await _authBloc.invalidateSession();
    if (_disposed) return false;
    await _bottomSheetService.showLoginBottomSheet();
    return !_disposed &&
        _authBloc.state.status == AuthStatus.authenticated &&
        await _authRepository.isLoggedIn();
  }

  DioException _unauthorized(PendingRequest request) =>
      request.error ??
      DioException(
        requestOptions: request.requestOptions,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: request.requestOptions,
          statusCode: 401,
        ),
      );

  Future<void> _onUnauthorized(PendingRequest request) async {
    if (_disposed) {
      request.handler.reject(_unauthorized(request));
      return;
    }
    _pending.add(request);
    int? replayGeneration;
    try {
      final recovery = _recoverSession(
        request.requestOptions.headers['Authorization'] as String?,
      );
      final cancelToken = request.requestOptions.cancelToken;
      final recovered = cancelToken == null
          ? await recovery
          : await Future.any<bool>([
              recovery,
              cancelToken.whenCancel.then<bool>((error) => throw error),
            ]);
      if (request.handler.isCompleted) return;
      if (!recovered || _disposed) {
        request.handler.reject(_unauthorized(request));
        return;
      }
      final original = request.requestOptions;
      replayGeneration = _authBloc.sessionGeneration;
      final response = await _networkService.retry(
        original.copyWith(
          headers: Map<String, dynamic>.from(original.headers),
          extra: {...original.extra, AuthRequestPolicy.retried: true},
          data: original.data is FormData
              ? (original.data as FormData).clone()
              : original.data,
        ),
      );
      if (!request.handler.isCompleted) request.handler.resolve(response);
    } catch (error, stackTrace) {
      if (error is DioException &&
          error.response?.statusCode == 401 &&
          error.requestOptions.extra[AuthRequestPolicy.retried] == true &&
          replayGeneration == _authBloc.sessionGeneration) {
        _hasRecovered = false;
        try {
          await _authBloc.invalidateSession();
        } catch (_) {
          // State/storage are blocked even if secure storage deletion fails.
        }
      }
      if (!request.handler.isCompleted) {
        request.handler.reject(
          error is DioException
              ? error
              : DioException(
                  requestOptions: request.requestOptions,
                  error: error,
                  stackTrace: stackTrace,
                ),
        );
      }
    } finally {
      _pending.remove(request);
    }
  }

  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    _subscription = null;
    for (final request in _pending.toList()) {
      if (!request.handler.isCompleted) {
        request.handler.reject(_unauthorized(request));
      }
    }
    _pending.clear();
  }
}
