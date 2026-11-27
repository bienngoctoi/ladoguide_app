import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Builds log-only copies. Never changes headers, payloads, or upload streams.
class LogRedactor {
  static const redacted = '[REDACTED]';

  static bool _isSensitive(String key) {
    final name = key.replaceAll(RegExp('[^a-zA-Z0-9]'), '').toLowerCase();
    return name.contains('password') ||
        name.contains('passwd') ||
        name.contains('passphrase') ||
        name.contains('token') ||
        name.contains('authorization') ||
        name.contains('cookie') ||
        name.contains('apikey') ||
        name.contains('secret') ||
        name.contains('credential') ||
        name.contains('session') ||
        name.contains('signature') ||
        name == 'key' ||
        name == 'pwd' ||
        name == 'pin' ||
        name == 'otp' ||
        name == 'auth' ||
        name == 'xauth' ||
        name == 'verificationcode' ||
        name == 'onetimecode';
  }

  static Map<String, Object?> map(Map value) => {
    for (final entry in value.entries)
      entry.key.toString(): _isSensitive(entry.key.toString())
          ? redacted
          : _value(entry.value),
  };

  static Uri uri(Uri value) => value.replace(
    userInfo: '',
    fragment: '',
    queryParameters: value.hasQuery
        ? {
            for (final entry in value.queryParametersAll.entries)
              entry.key: _isSensitive(entry.key)
                  ? [redacted]
                  : entry.value.map((item) {
                      final safe = _string(item);
                      return safe is String ? safe : jsonEncode(safe);
                    }).toList(),
          }
        : null,
  );

  static Object? body(Object? value) {
    if (value is FormData) {
      // Keep duplicate fields visible without reading/finalizing upload streams.
      return {
        'fields': [
          for (final field in value.fields)
            {
              field.key: _isSensitive(field.key)
                  ? redacted
                  : _string(field.value),
            },
        ],
        'files': [
          for (final file in value.files) {file.key: '[file omitted]'},
        ],
      };
    }
    if (value is String) {
      final text = value.trim();
      if (text.startsWith('{') || text.startsWith('[')) {
        try {
          return _value(jsonDecode(text));
        } on FormatException {
          return '[unstructured text omitted]';
        }
      }
      // Dio also accepts application/x-www-form-urlencoded strings.
      if (text.contains('=') && !text.contains('\n')) {
        try {
          return map(Uri.splitQueryString(text));
        } on FormatException {
          return '[unstructured text omitted]';
        }
      }
      return '[unstructured text omitted]';
    }
    return _value(value);
  }

  static String encode(Object? value) =>
      const JsonEncoder.withIndent('  ').convert(body(value));

  static Object? _value(Object? value) {
    if (value == null || value is num || value is bool) return value;
    if (value is TypedData) return '[binary body omitted]';
    if (value is Map) return map(value);
    if (value is List) return value.map(_value).toList();
    if (value is String) return _string(value);
    // An unknown object's toString() can expose a token or raw request body.
    return '[unsupported payload omitted]';
  }

  static Object? _string(String value) {
    final text = value.trim();
    if (text.startsWith('{') || text.startsWith('[')) {
      try {
        return _value(jsonDecode(text));
      } on FormatException {
        return '[unstructured text omitted]';
      }
    }
    final parsed = Uri.tryParse(value);
    if (parsed != null && parsed.hasScheme && parsed.hasAuthority) {
      return uri(parsed).toString();
    }
    if (text.contains('=') && !text.contains('\n')) {
      try {
        final fields = Uri.splitQueryString(text);
        if (fields.keys.any(_isSensitive)) return map(fields);
      } on FormatException {
        return '[unstructured text omitted]';
      }
    }
    return value;
  }
}
