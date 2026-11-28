import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'discovery_remote_data_source.g.dart';

@RestApi()
abstract class DiscoveryRemoteDataSource {
  factory DiscoveryRemoteDataSource(Dio dio, {String? baseUrl}) =
      _DiscoveryRemoteDataSource;

  @GET('/places/featured')
  Future<dynamic> featuredPlaces(@Query('limit') int limit);
  @GET('/articles/featured')
  Future<dynamic> featuredArticles(@Query('limit') int limit);
  @GET('/search/global')
  Future<dynamic> search(@Queries() Map<String, dynamic> query);
  @GET('/taxonomy/all')
  Future<dynamic> topics();
  @GET('/taxonomy/{group}/{slug}')
  Future<dynamic> topic(@Path('group') String group, @Path('slug') String slug);
  @GET('/places')
  Future<dynamic> topicPlaces(@Queries() Map<String, dynamic> query);
  @GET('/weather/places/{id}')
  Future<dynamic> placeWeather(@Path('id') String id);
  @GET('/weather')
  Future<dynamic> weather(@Queries() Map<String, dynamic> query);
  @GET('')
  Future<dynamic> connection();
  @GET('/health')
  Future<dynamic> health();
  @GET('/config')
  Future<dynamic> configuration();
}
