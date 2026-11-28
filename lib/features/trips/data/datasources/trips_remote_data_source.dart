import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'trips_remote_data_source.g.dart';

@RestApi()
abstract class TripsRemoteDataSource {
  factory TripsRemoteDataSource(Dio dio, {String? baseUrl}) =
      _TripsRemoteDataSource;

  @GET('/trips/public')
  Future<dynamic> publicTrips(@Queries() Map<String, dynamic> query);
  @GET('/trips/{id}')
  Future<dynamic> detail(@Path('id') String id);
  @POST('/trips')
  Future<dynamic> create(@Body() Map<String, dynamic> payload);
  @POST('/trips/{id}/days')
  Future<dynamic> addDays(
    @Path('id') String id,
    @Body() Map<String, dynamic> payload,
  );
  @POST('/trips/{id}/items')
  Future<dynamic> addItems(
    @Path('id') String id,
    @Body() Map<String, dynamic> payload,
  );
  @DELETE('/trips/{id}/items/{itemId}')
  Future<dynamic> deleteItem(
    @Path('id') String id,
    @Path('itemId') String itemId,
  );
  @POST('/trips/{id}/optimize-route')
  Future<dynamic> optimizeRoute(@Path('id') String id);
  @POST('/trips/{id}/optimize')
  Future<dynamic> optimize(@Path('id') String id);
  @POST('/trips/{id}/clone')
  Future<dynamic> clone(@Path('id') String id);
  @DELETE('/trips/{id}')
  Future<dynamic> delete(@Path('id') String id);
  @GET('/places/search')
  Future<dynamic> searchPlaces(@Query('q') String query);
}
