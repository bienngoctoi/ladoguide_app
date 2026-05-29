import 'package:dio/dio.dart';

import '../base/api_response.dart';
import '../network/dio_client.dart';

class NetworkService {
  NetworkService(this._dioClient);

  final DioClient _dioClient;

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(dynamic raw)? mapper,
    Options? options,
  }) async {
    final response = await _dioClient.dio.get<dynamic>(
      path,
      queryParameters: queryParameters,
      options: options,
    );
    return ApiResponse<T>.fromJson(response.data as Map<String, dynamic>, mapper);
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    dynamic body,
    T Function(dynamic raw)? mapper,
    Options? options,
  }) async {
    final response = await _dioClient.dio.post<dynamic>(
      path,
      data: body,
      options: options,
    );
    return ApiResponse<T>.fromJson(response.data as Map<String, dynamic>, mapper);
  }

  Future<Response<dynamic>> retry(RequestOptions requestOptions) async {
    return _dioClient.dio.fetch<dynamic>(requestOptions);
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic raw)? mapper,
    Options? options,
  }) async {
    final response = await _dioClient.dio.put<dynamic>(
      path,
      data: body,
      queryParameters: queryParameters,
      options: options,
    );
    return ApiResponse<T>.fromJson(response.data as Map<String, dynamic>, mapper);
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic raw)? mapper,
    Options? options,
  }) async {
    final response = await _dioClient.dio.delete<dynamic>(
      path,
      data: body,
      queryParameters: queryParameters,
      options: options,
    );
    return ApiResponse<T>.fromJson(response.data as Map<String, dynamic>, mapper);
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic raw)? mapper,
    Options? options,
  }) async {
    final response = await _dioClient.dio.patch<dynamic>(
      path,
      data: body,
      queryParameters: queryParameters,
      options: options,
    );
    return ApiResponse<T>.fromJson(response.data as Map<String, dynamic>, mapper);
  }
}
