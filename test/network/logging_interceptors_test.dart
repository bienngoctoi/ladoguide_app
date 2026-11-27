import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/network/interceptors/curl_logger_interceptor.dart';
import 'package:ladoguide_app/core/network/interceptors/log_redactor.dart';
import 'package:ladoguide_app/core/network/interceptors/logging_interceptor.dart';

class _OpaquePayload {
  @override
  String toString() => 'opaque-secret';
}

class _RecordingErrorHandler extends ErrorInterceptorHandler {
  DioException? forwarded;

  @override
  void next(DioException error) => forwarded = error;
}

void main() {
  test('both loggers redact credentials without changing the live request', () {
    final messages = <String>[];
    final logger = LoggingInterceptor(logMessage: messages.add);
    final curl = CurlLoggerInterceptor(logMessage: messages.add);
    final options = RequestOptions(
      path: 'https://uri-user:uri-password@example.invalid/auth/login',
      method: 'POST',
      queryParameters: {
        'Refresh_Token': 'query-refresh-secret',
        'x-amz-signature': 'signed-url-secret',
        'filters': '{"password":"query-json-secret","city":"Da Lat"}',
        'page': 2,
      },
      headers: {
        'aUtHoRiZaTiOn': 'Bearer header-token-secret',
        'X-API-KEY': 'header-api-secret',
        'Cookie': 'session=cookie-secret',
        'Accept': 'application/json',
      },
      data: {
        'email': 'traveler@example.invalid',
        'Password': 'login-password-secret',
        'details': [
          {'client_secret': 'client-secret', 'country': 'VN'},
          {
            'nested': {'oldPassword': 'old-password-secret'},
          },
        ],
        'callback':
            'https://nested-user:nested-password@example.invalid/callback'
            '?access_token=nested-url-secret#fragment-secret',
      },
    );
    final response = Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'data': {'Access_Token': 'response-access-secret'},
        'rows': [
          {'refreshToken': 'response-refresh-secret'},
        ],
        'title': 'Featured places',
      },
    );
    final failure = DioException(
      requestOptions: options,
      response: response,
      message: 'raw-error-message-secret: ${options.uri}',
    );

    logger.onRequest(options, RequestInterceptorHandler());
    logger.onResponse(response, ResponseInterceptorHandler());
    final errorHandler = _RecordingErrorHandler();
    logger.onError(failure, errorHandler);
    expect(errorHandler.forwarded, same(failure));
    curl.onResponse(response, ResponseInterceptorHandler());
    curl.onError(failure, _RecordingErrorHandler());

    expect(messages, hasLength(5));
    final output = messages.join('\n');
    for (final secret in [
      'uri-user',
      'uri-password',
      'query-refresh-secret',
      'signed-url-secret',
      'query-json-secret',
      'header-token-secret',
      'header-api-secret',
      'cookie-secret',
      'login-password-secret',
      'client-secret',
      'old-password-secret',
      'nested-user',
      'nested-password',
      'nested-url-secret',
      'fragment-secret',
      'response-access-secret',
      'response-refresh-secret',
      'raw-error-message-secret',
    ]) {
      expect(output, isNot(contains(secret)), reason: 'Leaked $secret');
    }
    expect(output, contains(LogRedactor.redacted));
    expect(output, contains('page=2'));
    expect(output, contains('traveler@example.invalid'));
    expect(output, contains('Featured places'));
    expect(output, contains('application/json'));
    expect(output, contains('curl -i'));

    // Redaction must not remove credentials from the actual HTTP request.
    expect(options.headers['aUtHoRiZaTiOn'], 'Bearer header-token-secret');
    expect(options.queryParameters['Refresh_Token'], 'query-refresh-secret');
    expect((options.data as Map)['Password'], 'login-password-secret');
    expect(options.uri.userInfo, 'uri-user:uri-password');
  });

  test('raw JSON, form strings and multipart fields use the same redaction', () {
    final messages = <String>[];
    final logger = LoggingInterceptor(logMessage: messages.add);
    final curl = CurlLoggerInterceptor(logMessage: messages.add);
    final form = FormData.fromMap({
      'user[Password]': 'multipart-password-secret',
      'metadata': '{"accessToken":"multipart-json-secret","city":"Da Lat"}',
      'city': 'Da Lat',
      'photo': MultipartFile.fromBytes([
        1,
        2,
        3,
      ], filename: 'private-filename-secret.jpg'),
    });
    for (final payload in [
      '{"PASSWORD":"json-password-secret","nested":[{"refresh_token":"json-refresh-secret"}],"city":"Da Lat"}',
      'password=form-password-secret&refresh_token=form-refresh-secret&city=Da+Lat',
      form,
    ]) {
      final request = RequestOptions(
        path: 'https://example.invalid/auth/login',
        method: 'POST',
        data: payload,
      );
      logger.onRequest(request, RequestInterceptorHandler());
      curl.onResponse(
        Response(requestOptions: request, statusCode: 200),
        ResponseInterceptorHandler(),
      );
    }

    final output = messages.join('\n');
    for (final secret in [
      'json-password-secret',
      'json-refresh-secret',
      'form-password-secret',
      'form-refresh-secret',
      'multipart-password-secret',
      'multipart-json-secret',
      'private-filename-secret',
    ]) {
      expect(output, isNot(contains(secret)));
    }
    expect(output, contains('Da Lat'));
    expect(output, contains('[file omitted]'));
    expect(form.isFinalized, isFalse);
    expect(
      form.fields.where((entry) => entry.key == 'user[Password]').single.value,
      'multipart-password-secret',
    );
    expect(form.files.single.value.isFinalized, isFalse);
  });

  test('unknown, binary and unstructured bodies are omitted safely', () {
    final messages = <String>[];
    final logger = LoggingInterceptor(logMessage: messages.add);
    final curl = CurlLoggerInterceptor(logMessage: messages.add);
    for (final payload in [
      _OpaquePayload(),
      'plain-text-secret',
      Uint8List.fromList('binary-secret'.codeUnits),
      '{"password":"malformed-json-secret"',
    ]) {
      final request = RequestOptions(path: '/upload', data: payload);
      logger.onRequest(request, RequestInterceptorHandler());
      curl.onError(
        DioException(requestOptions: request),
        _RecordingErrorHandler(),
      );
    }
    final output = messages.join('\n');
    expect(output, isNot(contains('opaque-secret')));
    expect(output, isNot(contains('plain-text-secret')));
    expect(output, isNot(contains('binary-secret')));
    expect(output, isNot(contains('malformed-json-secret')));
    expect(output, contains('[binary body omitted]'));
    expect(output, contains('[unsupported payload omitted]'));
  });

  test('cURL quotes shell syntax and multipart omission is safe', () {
    final messages = <String>[];
    final curl = CurlLoggerInterceptor(logMessage: messages.add);
    curl.onResponse(
      Response(
        requestOptions: RequestOptions(
          path: 'https://example.invalid/places',
          method: 'POST',
          data: {'title': "O'Brien \$(id) `whoami`"},
        ),
      ),
      ResponseInterceptorHandler(),
    );
    expect(messages.single, contains("O'\\''Brien"));
    expect(messages.single, contains("-d '"));

    messages.clear();
    CurlLoggerInterceptor(
      convertFormData: false,
      logMessage: messages.add,
    ).onResponse(
      Response(
        requestOptions: RequestOptions(
          path: '/upload',
          data: FormData.fromMap({'password': 'unconverted-secret'}),
        ),
      ),
      ResponseInterceptorHandler(),
    );
    expect(messages.single, isNot(contains('unconverted-secret')));
    expect(messages.single, contains('[multipart body omitted]'));
  });
}
