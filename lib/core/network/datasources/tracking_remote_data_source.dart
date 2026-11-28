import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'tracking_remote_data_source.g.dart';

@RestApi()
abstract class TrackingRemoteDataSource {
  factory TrackingRemoteDataSource(Dio dio, {String? baseUrl}) =
      _TrackingRemoteDataSource;

  @POST('/track')
  Future<dynamic> track(@Body() Map<String, dynamic> payload);

  @POST('/track-batch')
  Future<dynamic> batch(@Body() Map<String, dynamic> payload);
}
