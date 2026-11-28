import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

part 'account_remote_data_source.g.dart';

@RestApi()
abstract class AccountRemoteDataSource {
  factory AccountRemoteDataSource(Dio dio, {String? baseUrl}) =
      _AccountRemoteDataSource;

  @GET('/user/profile')
  Future<dynamic> profile();
  @GET('/users/{username}')
  Future<dynamic> publicProfile(@Path('username') String username);
  @PUT('/user/profile')
  Future<dynamic> updateProfile(@Body() FormData data);
  @GET('/user/{collection}')
  Future<dynamic> collection(
    @Path('collection') String collection,
    @Query('page') int page,
    @Query('per_page') int perPage,
  );
  @DELETE('/user/favorites/{id}')
  Future<dynamic> removeFavorite(@Path('id') String id);
  @PUT('/reviews/{id}')
  Future<dynamic> updateReview(
    @Path('id') String id,
    @Body() Map<String, dynamic> data,
  );
  @DELETE('/reviews/{id}')
  Future<dynamic> deleteReview(@Path('id') String id);
  @POST('/user/notifications/{id}/read')
  Future<dynamic> readNotification(@Path('id') String id);
  @POST('/user/notifications/read-all')
  Future<dynamic> readAllNotifications();
  @DELETE('/user/notifications/{id}')
  Future<dynamic> deleteNotification(@Path('id') String id);
  @DELETE('/user/notifications')
  Future<dynamic> deleteAllNotifications();
  @POST('/user/vouchers/{id}/toggle')
  Future<dynamic> toggleVoucher(@Path('id') String id);
  @POST('/user/claim-location')
  Future<dynamic> claim(@Body() Map<String, dynamic> data);
  @POST('/user/place-submissions')
  Future<dynamic> submitPlace(@Body() FormData data);
  @GET('/user/profile-views')
  Future<dynamic> profileViews();
  @GET('/places')
  Future<dynamic> searchPlaces(
    @Query('search') String search,
    @Query('per_page') int perPage,
  );
  @GET('/taxonomy/{taxonomy}')
  Future<dynamic> taxonomy(
    @Path('taxonomy') String taxonomy,
    @Query('with_children') bool? withChildren,
  );
  @POST('/google-maps/resolve')
  Future<dynamic> resolveMapUrl(@Body() Map<String, dynamic> data);
  @GET('/geocode/address')
  Future<dynamic> geocodeAddress(@Query('address') String address);
  @POST('/newsletter')
  Future<dynamic> subscribeNewsletter(@Body() Map<String, dynamic> data);
}
