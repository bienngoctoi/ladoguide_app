import '../../../../core/base/api_payload.dart';
import '../../domain/entities/trip_item_input.dart';
import '../../domain/repositories/trips_repository.dart';
import '../datasources/trips_remote_data_source.dart';
import '../models/trip_payloads.dart';

class TripsRepositoryImpl implements TripsRepository {
  TripsRepositoryImpl(this._remoteDataSource);
  final TripsRemoteDataSource _remoteDataSource;

  String _id(String value) => Uri.encodeComponent(value);

  dynamic _read(dynamic raw) {
    ApiPayload.validate(raw);
    return raw;
  }

  Map<String, dynamic> _trip(dynamic raw) {
    final object = ApiPayload.object(_read(raw));
    return object['trip'] is Map
        ? Map<String, dynamic>.from(object['trip'] as Map)
        : object;
  }

  @override
  Future<List<Map<String, dynamic>>> publicTrips({
    String? city,
    int? days,
    String? sort,
  }) async => ApiPayload.items(
    _read(
      await _remoteDataSource.publicTrips({
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        if (days != null) 'days': days,
        if (sort != null && sort.trim().isNotEmpty) 'sort': sort.trim(),
      }),
    ),
  );
  @override
  Future<Map<String, dynamic>> detail(String id) async =>
      _trip(await _remoteDataSource.detail(_id(id)));
  @override
  Future<Map<String, dynamic>> create({
    required String name,
    String description = '',
    bool isPublic = false,
  }) async => _trip(
    await _remoteDataSource.create(
      TripPayloads.create(
        name: name,
        description: description,
        isPublic: isPublic,
      ),
    ),
  );
  @override
  Future<void> addDays(String id, List<DateTime> dates) async {
    _read(await _remoteDataSource.addDays(_id(id), TripPayloads.days(dates)));
  }

  @override
  Future<void> addItems(
    String id,
    DateTime date,
    List<TripItemInput> items,
  ) async {
    _read(
      await _remoteDataSource.addItems(
        _id(id),
        TripPayloads.items(onDate: date, items: items),
      ),
    );
  }

  @override
  Future<void> deleteItem(String id, String itemId) async {
    _read(await _remoteDataSource.deleteItem(_id(id), _id(itemId)));
  }

  @override
  Future<void> optimizeRoute(String id) async {
    _read(await _remoteDataSource.optimizeRoute(_id(id)));
  }

  @override
  Future<void> optimize(String id) async {
    _read(await _remoteDataSource.optimize(_id(id)));
  }

  @override
  Future<Map<String, dynamic>> clone(String id) async =>
      _trip(await _remoteDataSource.clone(_id(id)));
  @override
  Future<void> delete(String id) async {
    _read(await _remoteDataSource.delete(_id(id)));
  }

  @override
  Future<List<Map<String, dynamic>>> searchPlaces(String query) async =>
      ApiPayload.items(
        _read(await _remoteDataSource.searchPlaces(query.trim())),
      );
}
