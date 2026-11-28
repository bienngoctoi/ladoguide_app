import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/error_message.dart';

import '../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class _SessionRestoreRequested extends AuthEvent {
  const _SessionRestoreRequested(this.completion);
  final Completer<bool> completion;
}

class _SessionInvalidated extends AuthEvent {
  const _SessionInvalidated(this.operation, this.message, this.completion);
  final int operation;
  final String? message;
  final Completer<void> completion;
}

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._authRepository) : super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthRegisterRequested>(
      (event, emit) => _enroll(
        emit,
        event.email,
        (repository) => repository.register(
          name: event.name,
          email: event.email,
          password: event.password,
          passwordConfirmation: event.passwordConfirmation,
          username: event.username,
        ),
      ),
    );
    on<AuthGoogleLoginRequested>(
      (event, emit) => _enroll(
        emit,
        event.email,
        (repository) => repository.loginWithGoogle(event.accessToken),
      ),
    );
    on<_SessionRestoreRequested>((event, emit) async {
      event.completion.complete(await _restore(emit));
    });
    on<_SessionInvalidated>((event, emit) async {
      try {
        await _invalidate(event.operation, event.message, emit);
        event.completion.complete();
      } catch (error, stackTrace) {
        event.completion.completeError(error, stackTrace);
      }
    });
  }

  final AuthRepository _authRepository;
  int _operation = 0;

  /// Changes whenever login, logout or invalidation supersedes pending work.
  int get sessionGeneration => _operation;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    if (state.status != AuthStatus.loading) await _restore(emit);
  }

  /// Called after refresh as well as startup, so UI follows the stored session.
  Future<bool> restoreSession() {
    if (isClosed) return Future<bool>.value(false);
    final completion = Completer<bool>();
    add(_SessionRestoreRequested(completion));
    return completion.future;
  }

  Future<bool> _restore(Emitter<AuthState> emit) async {
    final operation = _operation;
    try {
      final loggedIn = await _authRepository.isLoggedIn();
      if (operation != _operation || emit.isDone) return false;
      emit(
        state.copyWith(
          status: loggedIn
              ? AuthStatus.authenticated
              : AuthStatus.unauthenticated,
          clearEmail: !loggedIn,
        ),
      );
      return loggedIn;
    } catch (_) {
      if (operation == _operation) {
        try {
          await _invalidate(
            ++_operation,
            'Không thể khôi phục phiên đăng nhập. Vui lòng đăng nhập lại.',
            emit,
          );
        } catch (_) {
          // The authenticated UI state has already been removed.
        }
      }
      return false;
    }
  }

  /// Completes only after state and local storage have been invalidated.
  Future<void> invalidateSession({String? message}) {
    if (isClosed) return _authRepository.clearSession();
    final completion = Completer<void>();
    add(_SessionInvalidated(++_operation, message, completion));
    return completion.future;
  }

  Future<void> _invalidate(
    int operation,
    String? message,
    Emitter<AuthState> emit,
  ) async {
    if (operation != _operation) return;
    emit(AuthState(message: message));
    try {
      await _authRepository.clearSession();
    } catch (_) {
      if (operation == _operation && !emit.isDone) {
        emit(
          const AuthState(
            message:
                'Không thể xóa dữ liệu đăng nhập trên thiết bị. Vui lòng thử lại.',
          ),
        );
      }
      rethrow;
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    final operation = ++_operation;
    emit(const AuthState(status: AuthStatus.loading));
    try {
      await _authRepository.login(email: event.email, password: event.password);
      if (operation == _operation && !emit.isDone) {
        emit(AuthState(status: AuthStatus.authenticated, email: event.email));
      }
    } catch (error) {
      if (operation == _operation && !emit.isDone) {
        emit(
          AuthState(
            status: AuthStatus.failure,
            message: ErrorMessage.from(error),
          ),
        );
      }
    }
  }

  Future<void> _enroll(
    Emitter<AuthState> emit,
    String email,
    Future<void> Function(AuthEnrollmentRepository) action,
  ) async {
    final operation = ++_operation;
    emit(const AuthState(status: AuthStatus.loading));
    try {
      final repository = _authRepository;
      if (repository is! AuthEnrollmentRepository) {
        throw StateError('Đăng ký hiện chưa khả dụng.');
      }
      await action(repository as AuthEnrollmentRepository);
      if (operation == _operation && !emit.isDone) {
        emit(AuthState(status: AuthStatus.authenticated, email: email));
      }
    } catch (error) {
      if (operation == _operation && !emit.isDone) {
        emit(
          AuthState(
            status: AuthStatus.failure,
            message: ErrorMessage.from(error),
          ),
        );
      }
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final operation = ++_operation;
    emit(const AuthState());
    try {
      await _authRepository.logout();
    } catch (_) {
      if (operation == _operation && !emit.isDone) {
        emit(
          const AuthState(
            message:
                'Không thể xóa dữ liệu đăng nhập trên thiết bị. Vui lòng thử lại.',
          ),
        );
      }
    }
  }
}
