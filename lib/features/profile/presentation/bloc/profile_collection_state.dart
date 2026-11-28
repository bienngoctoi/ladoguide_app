import 'package:equatable/equatable.dart';

enum ProfileCollectionStatus { initial, loading, success, failure }

class ProfileCollectionState extends Equatable {
  const ProfileCollectionState({
    this.status = ProfileCollectionStatus.initial,
    this.page = 1,
    this.items = const [],
    this.lastPage,
    this.message,
  });
  final ProfileCollectionStatus status;
  final int page;
  final List<Map<String, dynamic>> items;
  final int? lastPage;
  final String? message;
  bool get hasMore => lastPage == null ? items.length == 20 : page < lastPage!;
  @override
  List<Object?> get props => [status, page, items, lastPage, message];
}
