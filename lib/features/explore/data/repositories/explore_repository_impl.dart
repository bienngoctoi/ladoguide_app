import '../../../../core/base/api_payload.dart';
import '../../domain/entities/explore_page_result.dart';
import '../../domain/repositories/explore_repository.dart';
import '../datasources/explore_remote_data_source.dart';

class ExploreRepositoryImpl implements ExploreRepository {
  ExploreRepositoryImpl(this._remoteDataSource);
  final ExploreRemoteDataSource _remoteDataSource;

  List<Map<String, dynamic>> _items(dynamic raw) {
    ApiPayload.validate(raw);
    return ApiPayload.items(raw);
  }

  @override
  Future<ExplorePageResult> search(Map<String, dynamic> query) async {
    final raw = await _remoteDataSource.search(query);
    final places = _items(raw);
    return ExplorePageResult(
      places: places,
      hasMore: _hasNextPage(raw, query['page'] as int? ?? 1, places.length),
    );
  }

  @override
  Future<List<Map<String, dynamic>>> suggestions(String keyword) async {
    final raw = await _remoteDataSource.suggestions(keyword.trim());
    ApiPayload.validate(raw);
    if (raw is Map &&
        raw['data'] is Map &&
        raw['data']['suggestions'] is List) {
      return ApiPayload.items(raw['data']['suggestions']);
    }
    if (raw is Map && raw['suggestions'] is List) {
      return ApiPayload.items(raw['suggestions']);
    }
    return ApiPayload.items(raw);
  }

  @override
  Future<List<Map<String, dynamic>>> areas() async =>
      _items(await _remoteDataSource.areas());
  @override
  Future<List<Map<String, dynamic>>> types() async =>
      _items(await _remoteDataSource.types());
  @override
  Future<List<Map<String, dynamic>>> vibes() async =>
      _items(await _remoteDataSource.vibes());

  bool _hasNextPage(dynamic raw, int page, int count) {
    if (raw is Map) {
      final meta = raw['meta'];
      if (meta is Map && meta['last_page'] != null) {
        return page < (int.tryParse('${meta['last_page']}') ?? page);
      }
      if (raw.containsKey('last_page')) {
        return page < (int.tryParse('${raw['last_page']}') ?? page);
      }
      if (raw.containsKey('next_page_url')) return raw['next_page_url'] != null;
      if (raw['links'] is Map && (raw['links'] as Map).containsKey('next')) {
        return raw['links']['next'] != null;
      }
      if (raw['data'] is Map) return _hasNextPage(raw['data'], page, count);
    }
    return count >= 12;
  }
}
