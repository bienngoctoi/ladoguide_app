import '../../data/models/destination_model.dart';

abstract class HomeRepository {
  Future<List<DestinationModel>> getFeaturedDestinations();
}
