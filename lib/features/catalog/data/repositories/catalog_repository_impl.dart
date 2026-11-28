import '../../../../core/base/api_payload.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_remote_data_source.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this._remoteDataSource);
  final CatalogRemoteDataSource _remoteDataSource;

  Future<dynamic> _read(Future<dynamic> request) async {
    final response = await request;
    return ApiPayload.validate(response);
  }

  @override
  Future<dynamic> featuredPlaces(Map<String, dynamic> query) =>
      _read(_remoteDataSource.featuredPlaces(query));

  @override
  Future<dynamic> premiumPlaces(Map<String, dynamic> query) =>
      _read(_remoteDataSource.premiumPlaces(query));

  @override
  Future<dynamic> place(String id) =>
      _read(_remoteDataSource.place(Uri.encodeComponent(id)));

  @override
  Future<dynamic> placeBySlug(String slug) =>
      _read(_remoteDataSource.placeBySlug(Uri.encodeComponent(slug)));

  @override
  Future<dynamic> favorites(Map<String, dynamic> query) =>
      _read(_remoteDataSource.favorites(query));

  @override
  Future<dynamic> removeFavorite(String id) =>
      _read(_remoteDataSource.removeFavorite(Uri.encodeComponent(id)));

  @override
  Future<dynamic> addFavorite(Map<String, dynamic> data) =>
      _read(_remoteDataSource.addFavorite(data));

  @override
  Future<dynamic> articles(Map<String, dynamic> query) =>
      _read(_remoteDataSource.articles(query));

  @override
  Future<dynamic> article(String id) =>
      _read(_remoteDataSource.article(Uri.encodeComponent(id)));

  @override
  Future<dynamic> articleBySlug(String slug) =>
      _read(_remoteDataSource.articleBySlug(Uri.encodeComponent(slug)));

  @override
  Future<dynamic> categories() => _read(_remoteDataSource.categories());

  @override
  Future<dynamic> areas() => _read(_remoteDataSource.areas());

  @override
  Future<dynamic> types() => _read(_remoteDataSource.types());

  @override
  Future<dynamic> vibes() => _read(_remoteDataSource.vibes());

  @override
  Future<dynamic> vouchers(Map<String, dynamic> query) =>
      _read(_remoteDataSource.vouchers(query));

  @override
  Future<dynamic> savedVouchers(Map<String, dynamic> query) =>
      _read(_remoteDataSource.savedVouchers(query));

  @override
  Future<dynamic> voucher(String id) =>
      _read(_remoteDataSource.voucher(Uri.encodeComponent(id)));

  @override
  Future<dynamic> toggleVoucher(String id) =>
      _read(_remoteDataSource.toggleVoucher(Uri.encodeComponent(id)));

  @override
  Future<dynamic> reviews(Map<String, dynamic> query) =>
      _read(_remoteDataSource.reviews(query));

  @override
  Future<dynamic> myReviews(Map<String, dynamic> query) =>
      _read(_remoteDataSource.myReviews(query));

  @override
  Future<dynamic> placeReviews(String id, Map<String, dynamic> query) =>
      _read(_remoteDataSource.placeReviews(Uri.encodeComponent(id), query));

  @override
  Future<dynamic> deleteReview(String id) =>
      _read(_remoteDataSource.deleteReview(Uri.encodeComponent(id)));

  @override
  Future<dynamic> createReview(Map<String, dynamic> data) =>
      _read(_remoteDataSource.createReview(data));

  @override
  Future<dynamic> updateReview(String id, Map<String, dynamic> data) =>
      _read(_remoteDataSource.updateReview(Uri.encodeComponent(id), data));

  @override
  Future<dynamic> reviewStatistics() =>
      _read(_remoteDataSource.reviewStatistics());

  @override
  Future<dynamic> mapPlaces(Map<String, dynamic> query) =>
      _read(_remoteDataSource.mapPlaces(query));

  @override
  Future<dynamic> mapClusters(Map<String, dynamic> query) =>
      _read(_remoteDataSource.mapClusters(query));

  @override
  Future<dynamic> mapPlace(String id) =>
      _read(_remoteDataSource.mapPlace(Uri.encodeComponent(id)));

  @override
  Future<dynamic> mapRadius(Map<String, dynamic> query) =>
      _read(_remoteDataSource.mapRadius(query));

  @override
  Future<dynamic> nearbyPlaces(Map<String, dynamic> query) =>
      _read(_remoteDataSource.nearbyPlaces(query));

  @override
  Future<dynamic> resolveGoogleMaps(Map<String, dynamic> data) =>
      _read(_remoteDataSource.resolveGoogleMaps(data));

  @override
  Future<dynamic> geocodeAddress(Map<String, dynamic> query) =>
      _read(_remoteDataSource.geocodeAddress(query));

  @override
  Future<dynamic> reverseGeocode(Map<String, dynamic> query) =>
      _read(_remoteDataSource.reverseGeocode(query));

  @override
  Future<dynamic> mapRoute(Map<String, dynamic> query) =>
      _read(_remoteDataSource.mapRoute(query));
}
