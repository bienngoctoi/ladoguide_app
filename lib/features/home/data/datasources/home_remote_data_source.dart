import '../../../../core/services/network_service.dart';
import '../models/destination_model.dart';

class HomeRemoteDataSource {
  HomeRemoteDataSource(this._networkService);

  final NetworkService _networkService;

  Future<List<DestinationModel>> getFeaturedDestinations() async {
    final response = await _networkService.get<List<DestinationModel>>(
      '/places/featured',
      mapper: (raw) {
        final list = raw as List<dynamic>? ?? [];
        return list.map((e) => DestinationModel.fromJson(e as Map<String, dynamic>)).toList();
      },
    );
    return response.data ?? [];
  }
}
