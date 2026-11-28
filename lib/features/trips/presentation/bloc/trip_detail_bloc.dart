import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../profile/domain/repositories/account_repository.dart';
import '../../domain/repositories/trips_repository.dart';
import 'trip_detail_event.dart';
import 'trip_detail_state.dart';

class TripDetailBloc extends Bloc<TripDetailEvent, TripDetailState> {
  TripDetailBloc(this._repository, this._accountRepository, this._authBloc)
    : super(const TripDetailState()) {
    on<TripDetailEvent>((event, emit) async {
      if (event is TripDetailRequested) {
        await _load(event.id, emit, newlyCreated: event.newlyCreated);
      } else if (event is TripSessionChanged) {
        await _sessionChanged(event, emit);
      } else {
        await _mutate(event, emit);
      }
    });
    _authSubscription = _authBloc.stream.listen((_) {
      if (!isClosed) {
        add(
          TripSessionChanged(
            _loadedId ?? '',
            _authBloc.sessionGeneration,
            _authBloc.state.status == AuthStatus.authenticated,
          ),
        );
      }
    });
  }
  final TripsRepository _repository;
  final AccountRepository _accountRepository;
  final AuthBloc _authBloc;
  bool get sessionIsCurrent =>
      state.sessionActive &&
      state.sessionGeneration == _authBloc.sessionGeneration &&
      _authBloc.state.status == AuthStatus.authenticated;
  int _generation = 0;
  late final StreamSubscription _authSubscription;
  String? _loadedId;

  @override
  Future<void> close() async {
    await _authSubscription.cancel();
    await super.close();
  }

  Future<void> _load(
    String id,
    Emitter<TripDetailState> emit, {
    bool newlyCreated = false,
  }) async {
    _loadedId = id;
    final generation = ++_generation;
    final session = _authBloc.sessionGeneration;
    final authenticated = _authBloc.state.status == AuthStatus.authenticated;
    emit(
      state.copyWith(
        status: TripDetailStatus.loading,
        clearProfile: true,
        sessionGeneration: session,
        sessionActive: false,
        newlyCreated: false,
      ),
    );
    try {
      final trip = await _repository.detail(id);
      Map<String, dynamic>? profile;
      if (authenticated) {
        try {
          final raw = ApiPayload.object(await _accountRepository.profile());
          profile = raw['user'] is Map
              ? Map<String, dynamic>.from(raw['user'] as Map)
              : raw;
        } catch (_) {
          /* Public trips stay readable when profile loading fails. */
        }
      }
      if (!emit.isDone &&
          generation == _generation &&
          session == _authBloc.sessionGeneration &&
          authenticated ==
              (_authBloc.state.status == AuthStatus.authenticated)) {
        emit(
          state.copyWith(
            status: TripDetailStatus.success,
            trip: trip,
            profile: profile,
            sessionGeneration: session,
            sessionActive: authenticated,
            newlyCreated: newlyCreated && authenticated,
          ),
        );
      }
    } catch (error) {
      if (!emit.isDone && generation == _generation) {
        emit(
          state.copyWith(
            status: TripDetailStatus.failure,
            message: ErrorMessage.from(error),
          ),
        );
      }
    }
  }

  Future<void> _sessionChanged(
    TripSessionChanged event,
    Emitter<TripDetailState> emit,
  ) async {
    if (event.id.isEmpty || event.id != _loadedId) return;
    final generation = ++_generation;
    emit(
      state.copyWith(
        clearProfile: true,
        sessionGeneration: event.sessionGeneration,
        sessionActive: false,
        newlyCreated: false,
      ),
    );
    if (event.authenticated &&
        event.sessionGeneration == _authBloc.sessionGeneration) {
      await _load(event.id, emit);
    } else if (generation == _generation && !emit.isDone) {
      emit(state.copyWith(sessionActive: false, newlyCreated: false));
    }
  }

  Future<void> _mutate(
    TripDetailEvent event,
    Emitter<TripDetailState> emit,
  ) async {
    if (state.actionStatus == TripActionStatus.loading) return;
    final version = state.actionVersion + 1;
    emit(
      state.copyWith(
        actionStatus: TripActionStatus.loading,
        actionVersion: version,
      ),
    );
    try {
      final session = state.sessionGeneration;
      final isClone = event is TripCloned;
      if (!_sessionAllows(event, session, isClone: isClone)) {
        throw const _TripSessionChangedException();
      }
      String? clonedId;
      if (event is TripDaysAdded) {
        await _repository.addDays(event.id, event.dates);
      } else if (event is TripItemsAdded) {
        await _repository.addItems(event.id, event.date, event.items);
      } else if (event is TripItemDeleted) {
        await _repository.deleteItem(event.id, event.itemId);
      } else if (event is TripOptimized) {
        if (event.route) {
          await _repository.optimizeRoute(event.id);
        } else {
          await _repository.optimize(event.id);
        }
      } else if (event is TripCloned) {
        final result = await _repository.clone(event.id);
        clonedId = (result['id'] ?? result['trip_id'])?.toString();
      } else if (event is TripDeleted) {
        await _repository.delete(event.id);
      }
      if (!_sessionAllows(event, session, isClone: isClone)) {
        throw const _TripSessionChangedException();
      }
      if (!emit.isDone) {
        emit(
          state.copyWith(
            actionStatus: TripActionStatus.success,
            actionVersion: version,
            clonedId: clonedId,
          ),
        );
      }
    } catch (error) {
      if (!emit.isDone) {
        emit(
          state.copyWith(
            actionStatus: TripActionStatus.failure,
            actionVersion: version,
            actionMessage: ErrorMessage.from(error),
          ),
        );
      }
    }
  }

  bool _sessionAllows(
    TripDetailEvent event,
    int session, {
    required bool isClone,
  }) {
    final authenticated = _authBloc.state.status == AuthStatus.authenticated;
    if (session != _authBloc.sessionGeneration || !authenticated) return false;
    if (isClone) return true;
    return state.sessionActive &&
        state.sessionGeneration == session &&
        state.canEdit;
  }
}

class _TripSessionChangedException implements Exception {
  const _TripSessionChangedException();
}
