import 'package:equatable/equatable.dart';

enum CatalogDetailStatus { initial, loading, success, failure }

class CatalogDetailState extends Equatable {
  const CatalogDetailState({
    this.status = CatalogDetailStatus.initial,
    this.data,
    this.message,
    this.busy = false,
    this.saved,
    this.savedSession,
  });
  final CatalogDetailStatus status;
  final dynamic data;
  final String? message;
  final bool busy;
  final bool? saved;
  final int? savedSession;

  CatalogDetailState copyWith({
    CatalogDetailStatus? status,
    dynamic data,
    String? message,
    bool? busy,
    bool? saved,
    int? savedSession,
    bool clearSaved = false,
  }) => CatalogDetailState(
    status: status ?? this.status,
    data: data ?? this.data,
    message: message,
    busy: busy ?? this.busy,
    saved: clearSaved ? null : saved ?? this.saved,
    savedSession: savedSession ?? this.savedSession,
  );

  @override
  List<Object?> get props => [status, data, message, busy, saved, savedSession];
}
