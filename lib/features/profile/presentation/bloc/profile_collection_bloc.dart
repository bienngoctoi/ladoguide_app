import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/account_repository.dart';
import 'profile_collection_event.dart';
import 'profile_collection_state.dart';

class ProfileCollectionBloc
    extends Bloc<ProfileCollectionEvent, ProfileCollectionState> {
  ProfileCollectionBloc(this._repository)
    : super(const ProfileCollectionState()) {
    on<ProfileCollectionRequested>(_onRequested);
  }
  final AccountRepository _repository;
  int _generation = 0;
  Future<void> load(String collection, {int page = 1}) {
    if (isClosed) return Future.value();
    final completion = Completer<void>();
    add(
      ProfileCollectionRequested(
        collection,
        page: page,
        completion: completion,
      ),
    );
    return completion.future;
  }

  Future<void> _onRequested(
    ProfileCollectionRequested event,
    Emitter<ProfileCollectionState> emit,
  ) async {
    final generation = ++_generation;
    emit(
      ProfileCollectionState(
        status: ProfileCollectionStatus.loading,
        page: event.page,
      ),
    );
    try {
      final response = await _repository.collection(
        event.collection,
        page: event.page,
      );
      if (emit.isDone || generation != _generation) return;
      emit(
        ProfileCollectionState(
          status: ProfileCollectionStatus.success,
          page: event.page,
          items: ApiPayload.items(response),
          lastPage: _lastPage(response),
        ),
      );
    } catch (error) {
      if (!emit.isDone && generation == _generation) {
        emit(
          ProfileCollectionState(
            status: ProfileCollectionStatus.failure,
            page: event.page,
            message: ErrorMessage.from(error),
          ),
        );
      }
    } finally {
      event.completion?.complete();
    }
  }

  int? _lastPage(dynamic response) {
    if (response is! Map) return null;
    final meta = response['meta'];
    final data = response['data'];
    final value =
        (meta is Map ? meta['last_page'] : null) ??
        (data is Map ? data['last_page'] : null) ??
        response['last_page'];
    return value is num ? value.toInt() : int.tryParse('$value');
  }
}
