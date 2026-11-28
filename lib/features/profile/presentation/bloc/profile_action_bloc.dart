import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/error_message.dart';
import '../../domain/repositories/account_repository.dart';
import 'profile_action_event.dart';
import 'profile_action_state.dart';

class ProfileActionBloc extends Bloc<ProfileActionEvent, ProfileActionState> {
  ProfileActionBloc(this._repository) : super(const ProfileActionState()) {
    on<ProfileActionRequested>(_onRequested);
  }
  final AccountRepository _repository;
  Future<dynamic> execute(ProfileActionRequested request) {
    if (isClosed) {
      return Future.error(StateError('Profile action has been disposed.'));
    }
    final completion = Completer<dynamic>();
    add(
      ProfileActionRequested(
        request.action,
        id: request.id,
        data: request.data,
        upload: request.upload,
        completion: completion,
      ),
    );
    return completion.future;
  }

  Future<void> _onRequested(
    ProfileActionRequested event,
    Emitter<ProfileActionState> emit,
  ) async {
    if (state.busy) {
      event.completion?.completeError(
        StateError('A profile action is already running.'),
      );
      return;
    }
    emit(const ProfileActionState(status: ProfileActionStatus.loading));
    try {
      final result = await switch (event.action) {
        ProfileAction.updateProfile => _repository.updateProfile(event.upload!),
        ProfileAction.updateReview => _repository.updateReview(
          event.id,
          event.data,
        ),
        ProfileAction.removeFavorite => _repository.removeFavorite(event.id),
        ProfileAction.deleteReview => _repository.deleteReview(event.id),
        ProfileAction.readNotification => _repository.readNotification(
          event.id,
        ),
        ProfileAction.readAllNotifications =>
          _repository.readAllNotifications(),
        ProfileAction.deleteNotification => _repository.deleteNotification(
          event.id,
        ),
        ProfileAction.deleteAllNotifications =>
          _repository.deleteAllNotifications(),
        ProfileAction.toggleVoucher => _repository.toggleVoucher(event.id),
        ProfileAction.claimPlace => _repository.claim(event.data),
        ProfileAction.submitPlace => _repository.submitPlace(event.upload!),
        ProfileAction.subscribeNewsletter => _repository.subscribeNewsletter(
          event.data['email'] as String,
        ),
      };
      if (!emit.isDone) {
        emit(const ProfileActionState(status: ProfileActionStatus.success));
      }
      event.completion?.complete(result);
    } catch (error, stackTrace) {
      if (!emit.isDone) {
        emit(
          ProfileActionState(
            status: ProfileActionStatus.failure,
            message: ErrorMessage.from(error),
          ),
        );
      }
      event.completion?.completeError(error, stackTrace);
    }
  }
}
