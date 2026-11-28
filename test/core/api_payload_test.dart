import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/base/api_payload.dart';
import 'package:ladoguide_app/core/base/error_message.dart';
import 'package:ladoguide_app/core/base/app_exception.dart';

void main() {
  test('retains paging metadata while helpers handle resource envelopes', () {
    final result = ApiPayload.validate({
      'success': true,
      'data': {
        'data': [
          {'id': 2, 'title': 'Địa điểm kiểm thử'},
        ],
        'last_page': 3,
      },
    });
    expect(result['data']['last_page'], 3);
    expect(ApiPayload.items(result).single['id'], 2);
    expect(
      ApiPayload.object({
        'data': {
          'trip': {'id': 8, 'name': 'Chuyến đi'},
        },
      })['id'],
      8,
    );
  });

  test('business failure is not displayed as success or empty content', () {
    expect(
      () => ApiPayload.validate({'success': false, 'message': 'Không thể lưu'}),
      throwsA(isA<AppException>()),
    );
  });

  test('validation response keeps field messages for caller forms', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/reviews'),
      response: Response(
        requestOptions: RequestOptions(path: '/reviews'),
        statusCode: 422,
        data: {
          'errors': {
            'content': ['Nội dung quá ngắn'],
          },
        },
      ),
    );
    expect(ErrorMessage.from(error), 'Nội dung quá ngắn');
  });
}
