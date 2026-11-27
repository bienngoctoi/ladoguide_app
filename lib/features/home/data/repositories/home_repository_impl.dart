import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_data_source.dart';
import '../models/destination_model.dart';

class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(this._remoteDataSource);

  final HomeRemoteDataSource _remoteDataSource;

  @override
  Future<List<DestinationModel>> getFeaturedDestinations() async {
    final response = await _remoteDataSource.getFeaturedDestinations();
    return response.requireData(
      failureMessage: 'Không tải được dữ liệu địa điểm.',
    );
  }
}
