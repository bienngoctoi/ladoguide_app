import 'dart:async';

import 'package:dio/dio.dart';

import '../../features/auth/data/repositories/auth_repository_impl.dart';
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
    required AuthRepositoryImpl authRepository,
  })  : _authEventBus = authEventBus,
        _authBloc = authBloc,
        _bottomSheetService = bottomSheetService,
        _networkService = networkService,
        _authRepository = authRepository;

  final AuthEventBus _authEventBus;
  final AuthBloc _authBloc;
  final BottomSheetService _bottomSheetService;
  final NetworkService _networkService;
  final AuthRepositoryImpl _authRepository;
  StreamSubscription<PendingRequest>? _subscription;
  bool _authInProgress = false;

  void start() {
    _subscription = _authEventBus.onUnauthorized.listen(_onUnauthorized);
  }

  Future<void> _onUnauthorized(PendingRequest pendingRequest) async {
    if (_authInProgress) return;
    _authInProgress = true;

    try {
      final refreshed = await _authRepository.refreshToken();
      if (refreshed) {
        final response = await _networkService.retry(pendingRequest.requestOptions);
        pendingRequest.handler.resolve(response);
        _authInProgress = false;
        return;
      }

      await _bottomSheetService.showLoginBottomSheet();

      if (_authBloc.state.status == AuthStatus.authenticated) {
        final response = await _networkService.retry(pendingRequest.requestOptions);
        pendingRequest.handler.resolve(response);
      } else {
        pendingRequest.handler.reject(
          DioException(
            requestOptions: pendingRequest.requestOptions,
            response: Response(
              requestOptions: pendingRequest.requestOptions,
              statusCode: 401,
              data: {'message': 'Unauthorized'},
            ),
          ),
        );
      }
    } catch (e) {
      pendingRequest.handler.reject(
        DioException(
          requestOptions: pendingRequest.requestOptions,
          error: e,
        ),
      );
    } finally {
      _authInProgress = false;
    }
  }

  void dispose() => _subscription?.cancel();
}
