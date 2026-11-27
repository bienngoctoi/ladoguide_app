import '../entities/destination.dart';

abstract class HomeRepository {
  Future<List<Destination>> getFeaturedDestinations();
}
