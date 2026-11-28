import '../entities/trip_item_input.dart';

abstract class TripsRepository {
  Future<List<Map<String, dynamic>>> publicTrips({
    String? city,
    int? days,
    String? sort,
  });
  Future<Map<String, dynamic>> detail(String id);
  Future<Map<String, dynamic>> create({
    required String name,
    String description = '',
    bool isPublic = false,
  });
  Future<void> addDays(String id, List<DateTime> dates);
  Future<void> addItems(String id, DateTime date, List<TripItemInput> items);
  Future<void> deleteItem(String id, String itemId);
  Future<void> optimizeRoute(String id);
  Future<void> optimize(String id);
  Future<Map<String, dynamic>> clone(String id);
  Future<void> delete(String id);
  Future<List<Map<String, dynamic>>> searchPlaces(String query);
}
