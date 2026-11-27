import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

import '../../../../core/base/api_response.dart';
import '../models/destination_model.dart';

part 'home_remote_data_source.g.dart';

@RestApi()
abstract class HomeRemoteDataSource {
  factory HomeRemoteDataSource(Dio dio, {String? baseUrl}) =
      _HomeRemoteDataSource;

  @GET('/places/featured')
  Future<ApiListResponse<DestinationModel>> getFeaturedDestinations();
}
