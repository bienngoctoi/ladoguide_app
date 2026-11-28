enum HomeFeed { places, articles }

enum ServiceProbe { connection, health, configuration }

abstract class DiscoveryRepository {
  Future<dynamic> featured(HomeFeed feed);
  Future<dynamic> search(String keyword);
  Future<dynamic> topics();
  Future<dynamic> topic(String group, String slug);
  Future<dynamic> topicPlaces(String group, dynamic id, int page);
  Future<dynamic> weather({String? placeId});
  Future<dynamic> serviceStatus(ServiceProbe probe);
}
