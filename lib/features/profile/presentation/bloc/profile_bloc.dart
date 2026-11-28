import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/account_repository.dart';
import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc(this._repository) : super(const ProfileState()) {
    on<ProfileRequested>(_onRequested);
  }
  final AccountRepository _repository;

  Future<void> _onRequested(
    ProfileRequested event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.status == ProfileStatus.loading) return;
    emit(state.copyWith(status: ProfileStatus.loading));
    try {
      final profile = ApiPayload.object(await _repository.profile());
      if (emit.isDone) return;
      emit(state.copyWith(status: ProfileStatus.success, profile: profile));
    } catch (error) {
      if (emit.isDone) return;
      emit(
        state.copyWith(
          status: ProfileStatus.failure,
          message: ErrorMessage.from(error),
        ),
      );
    }
  }
}
