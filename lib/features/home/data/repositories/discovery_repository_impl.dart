import 'package:geolocator/geolocator.dart';
import '../../../../core/base/api_payload.dart';
import '../../../../core/base/app_exception.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/permission_service.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../datasources/discovery_remote_data_source.dart';

class DiscoveryRepositoryImpl implements DiscoveryRepository {
  DiscoveryRepositoryImpl(this._remote, this._location, this._permission);
  final DiscoveryRemoteDataSource _remote;
  final LocationService _location;
  final PermissionService _permission;

  Future<dynamic> _read(Future<dynamic> request) async =>
      ApiPayload.validate(await request);
  @override
  Future<dynamic> featured(HomeFeed feed) => _read(switch (feed) {
    HomeFeed.places => _remote.featuredPlaces(6),
    HomeFeed.articles => _remote.featuredArticles(6),
  });
  @override
  Future<dynamic> search(String keyword) => _read(
    _remote.search({
      'q': keyword.trim(),
      'types': 'places,articles,areas,types',
    }),
  );
  @override
  Future<dynamic> topics() => _read(_remote.topics());
  @override
  Future<dynamic> topic(String group, String slug) => _read(
    _remote.topic(Uri.encodeComponent(group), Uri.encodeComponent(slug)),
  );
  @override
  Future<dynamic> topicPlaces(String group, dynamic id, int page) => _read(
    _remote.topicPlaces({
      switch (group) {
        'areas' => 'area_id',
        'types' => 'type_id',
        _ => 'vibe_id',
      }: id,
      'page': page,
      'per_page': 12,
    }),
  );
  @override
  Future<dynamic> weather({String? placeId}) async {
    if (placeId != null) {
      return _read(_remote.placeWeather(Uri.encodeComponent(placeId)));
    }
    if (!await _permission.requestLocationPermission()) {
      throw AppException(
        'Bật dịch vụ vị trí và cho phép truy cập vị trí để xem thời tiết.',
      );
    }
    final Position? position = await _location.getCurrentPosition();
    if (position == null) {
      throw AppException(
        'Bật dịch vụ vị trí và cho phép truy cập vị trí để xem thời tiết.',
      );
    }
    return _read(
      _remote.weather({
        'lat': position.latitude,
        'lng': position.longitude,
        'include_forecast': true,
      }),
    );
  }

  @override
  Future<dynamic> serviceStatus(ServiceProbe probe) => _read(switch (probe) {
    ServiceProbe.connection => _remote.connection(),
    ServiceProbe.health => _remote.health(),
    ServiceProbe.configuration => _remote.configuration(),
  });
}
