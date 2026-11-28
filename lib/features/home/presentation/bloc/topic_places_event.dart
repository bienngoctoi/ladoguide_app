import 'package:equatable/equatable.dart';

abstract class TopicPlacesEvent extends Equatable {
  const TopicPlacesEvent();
  @override
  List<Object?> get props => [];
}

class TopicPlacesRequested extends TopicPlacesEvent {
  const TopicPlacesRequested({this.next = false});
  final bool next;
  @override
  List<Object?> get props => [next];
}
