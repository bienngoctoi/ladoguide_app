import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'catalog_remote_data_source.g.dart';

@RestApi()
abstract class CatalogRemoteDataSource {
  factory CatalogRemoteDataSource(Dio dio, {String? baseUrl}) =
      _CatalogRemoteDataSource;

  @GET('/places/featured')
  Future<dynamic> featuredPlaces(@Queries() Map<String, dynamic> query);

  @GET('/places/premium')
  Future<dynamic> premiumPlaces(@Queries() Map<String, dynamic> query);

  @GET('/places/{id}')
  Future<dynamic> place(@Path('id') String id);

  @GET('/places/slug/{slug}')
  Future<dynamic> placeBySlug(@Path('slug') String slug);

  @GET('/user/favorites')
  Future<dynamic> favorites(@Queries() Map<String, dynamic> query);

  @DELETE('/user/favorites/{id}')
  Future<dynamic> removeFavorite(@Path('id') String id);

  @POST('/user/favorites')
  Future<dynamic> addFavorite(@Body() Map<String, dynamic> data);

  @GET('/articles')
  Future<dynamic> articles(@Queries() Map<String, dynamic> query);

  @GET('/articles/{id}')
  Future<dynamic> article(@Path('id') String id);

  @GET('/articles/slug/{slug}')
  Future<dynamic> articleBySlug(@Path('slug') String slug);

  @GET('/taxonomy/categories')
  Future<dynamic> categories();

  @GET('/taxonomy/areas')
  Future<dynamic> areas();

  @GET('/taxonomy/types')
  Future<dynamic> types();

  @GET('/taxonomy/vibes')
  Future<dynamic> vibes();

  @GET('/vouchers')
  Future<dynamic> vouchers(@Queries() Map<String, dynamic> query);

  @GET('/user/vouchers')
  Future<dynamic> savedVouchers(@Queries() Map<String, dynamic> query);

  @GET('/vouchers/{id}')
  Future<dynamic> voucher(@Path('id') String id);

  @POST('/user/vouchers/{id}/toggle')
  Future<dynamic> toggleVoucher(@Path('id') String id);

  @GET('/reviews')
  Future<dynamic> reviews(@Queries() Map<String, dynamic> query);

  @GET('/reviews/user/my-reviews')
  Future<dynamic> myReviews(@Queries() Map<String, dynamic> query);

  @GET('/reviews/place/{id}')
  Future<dynamic> placeReviews(
    @Path('id') String id,
    @Queries() Map<String, dynamic> query,
  );

  @DELETE('/reviews/{id}')
  Future<dynamic> deleteReview(@Path('id') String id);

  @POST('/reviews')
  Future<dynamic> createReview(@Body() Map<String, dynamic> data);

  @PUT('/reviews/{id}')
  Future<dynamic> updateReview(
    @Path('id') String id,
    @Body() Map<String, dynamic> data,
  );

  @GET('/reviews/statistics')
  Future<dynamic> reviewStatistics();

  @GET('/map/places')
  Future<dynamic> mapPlaces(@Queries() Map<String, dynamic> query);

  @GET('/map/clusters')
  Future<dynamic> mapClusters(@Queries() Map<String, dynamic> query);

  @GET('/map/place/{id}')
  Future<dynamic> mapPlace(@Path('id') String id);

  @GET('/map/radius')
  Future<dynamic> mapRadius(@Queries() Map<String, dynamic> query);

  @GET('/places/nearby')
  Future<dynamic> nearbyPlaces(@Queries() Map<String, dynamic> query);

  @POST('/google-maps/resolve')
  Future<dynamic> resolveGoogleMaps(@Body() Map<String, dynamic> data);

  @GET('/geocode/address')
  Future<dynamic> geocodeAddress(@Queries() Map<String, dynamic> query);

  @GET('/geocode/reverse')
  Future<dynamic> reverseGeocode(@Queries() Map<String, dynamic> query);

  @GET('/map/route')
  Future<dynamic> mapRoute(@Queries() Map<String, dynamic> query);
}
