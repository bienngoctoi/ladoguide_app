import 'dart:async';
import 'package:equatable/equatable.dart';

abstract class ProfileCollectionEvent extends Equatable {
  const ProfileCollectionEvent();
}

class ProfileCollectionRequested extends ProfileCollectionEvent {
  const ProfileCollectionRequested(
    this.collection, {
    this.page = 1,
    this.completion,
  });
  final String collection;
  final int page;
  final Completer<void>? completion;
  @override
  List<Object?> get props => [collection, page, completion];
}
