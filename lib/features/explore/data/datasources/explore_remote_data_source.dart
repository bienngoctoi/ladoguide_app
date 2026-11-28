import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'explore_remote_data_source.g.dart';

@RestApi()
abstract class ExploreRemoteDataSource {
  factory ExploreRemoteDataSource(Dio dio, {String? baseUrl}) =
      _ExploreRemoteDataSource;
  @GET('/search/advanced')
  Future<dynamic> search(@Queries() Map<String, dynamic> query);
  @GET('/search/suggestions')
  Future<dynamic> suggestions(@Query('q') String keyword);
  @GET('/taxonomy/areas')
  Future<dynamic> areas();
  @GET('/taxonomy/types')
  Future<dynamic> types();
  @GET('/taxonomy/vibes')
  Future<dynamic> vibes();
}
