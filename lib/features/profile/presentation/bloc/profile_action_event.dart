import 'dart:async';
import 'package:equatable/equatable.dart';
import '../../domain/entities/account_upload.dart';

enum ProfileAction {
  updateProfile,
  updateReview,
  removeFavorite,
  deleteReview,
  readNotification,
  readAllNotifications,
  deleteNotification,
  deleteAllNotifications,
  toggleVoucher,
  claimPlace,
  submitPlace,
  subscribeNewsletter,
}

abstract class ProfileActionEvent extends Equatable {
  const ProfileActionEvent();
}

class ProfileActionRequested extends ProfileActionEvent {
  const ProfileActionRequested(
    this.action, {
    this.id,
    this.data = const {},
    this.upload,
    this.completion,
  });
  final ProfileAction action;
  final dynamic id;
  final Map<String, dynamic> data;
  final AccountUpload? upload;
  final Completer<dynamic>? completion;
  @override
  List<Object?> get props => [action, id, data, upload, completion];
}
