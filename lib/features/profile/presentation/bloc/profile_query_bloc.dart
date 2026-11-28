import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/error_message.dart';
import '../../domain/repositories/account_repository.dart';
import 'profile_query_event.dart';
import 'profile_query_state.dart';

class ProfileQueryBloc extends Bloc<ProfileQueryEvent, ProfileQueryState> {
  ProfileQueryBloc(this._repository) : super(const ProfileQueryState()) {
    on<ProfileQueryRequested>(_onRequested);
  }

  final AccountRepository _repository;
  int _generation = 0;

  Future<dynamic> load(ProfileQuery query) {
    if (isClosed) return Future.error(StateError('Profile query is closed.'));
    final completion = Completer<dynamic>();
    add(ProfileQueryRequested(query, completion));
    return completion.future;
  }

  Future<void> _onRequested(
    ProfileQueryRequested event,
    Emitter<ProfileQueryState> emit,
  ) async {
    final generation = ++_generation;
    emit(const ProfileQueryState(status: ProfileQueryStatus.loading));
    try {
      final result = switch (event.query.kind) {
        ProfileQueryKind.publicProfile => await _repository.publicProfile(
          event.query.value,
        ),
        ProfileQueryKind.profileViews => await _repository.profileViews(),
        ProfileQueryKind.searchPlaces => await _repository.searchPlaces(
          event.query.value,
        ),
        ProfileQueryKind.taxonomy => await _repository.taxonomy(
          event.query.value,
        ),
        ProfileQueryKind.taxonomies => await Future.wait([
          _repository.taxonomy('areas', withChildren: true),
          _repository.taxonomy('types', withChildren: true),
          _repository.taxonomy('vibes'),
        ]),
        ProfileQueryKind.resolveMapUrl => await _repository.resolveMapUrl(
          event.query.value,
        ),
        ProfileQueryKind.geocodeAddress => await _repository.geocodeAddress(
          event.query.value,
        ),
      };
      if (emit.isDone || generation != _generation) return;
      emit(ProfileQueryState(status: ProfileQueryStatus.success, data: result));
      event.completion.complete(result);
    } catch (error, stackTrace) {
      if (!emit.isDone && generation == _generation) {
        emit(
          ProfileQueryState(
            status: ProfileQueryStatus.failure,
            message: ErrorMessage.from(error),
          ),
        );
      }
      event.completion.completeError(error, stackTrace);
    }
  }
}
