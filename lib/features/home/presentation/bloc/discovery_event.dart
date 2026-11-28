import 'package:equatable/equatable.dart';
import '../../domain/repositories/discovery_repository.dart';

abstract class DiscoveryEvent extends Equatable {
  const DiscoveryEvent();
  @override
  List<Object?> get props => [];
}

class FeedRequested extends DiscoveryEvent {
  const FeedRequested(this.feed);
  final HomeFeed feed;
  @override
  List<Object?> get props => [feed];
}

class SearchRequested extends DiscoveryEvent {
  const SearchRequested(this.keyword);
  final String keyword;
  @override
  List<Object?> get props => [keyword];
}

class TopicsRequested extends DiscoveryEvent {
  const TopicsRequested();
}

class WeatherRequested extends DiscoveryEvent {
  const WeatherRequested({this.placeId});
  final String? placeId;
  @override
  List<Object?> get props => [placeId];
}

class ServiceStatusRequested extends DiscoveryEvent {
  const ServiceStatusRequested(this.probe);
  final ServiceProbe probe;
  @override
  List<Object?> get props => [probe];
}

class SearchInputChanged extends DiscoveryEvent {
  const SearchInputChanged();
}
