import 'app_exception.dart';

/// Shared envelope validation and extraction for heterogeneous API resources.
class ApiPayload {
  static dynamic validate(dynamic body) {
    if (body is Map && body['success'] == false) {
      throw AppException(
        body['message']?.toString() ?? 'Không thực hiện được yêu cầu.',
      );
    }
    if (body is String && body.trim().isNotEmpty) {
      throw const FormatException('Phản hồi máy chủ không đúng định dạng.');
    }
    return body;
  }

  static Map<String, dynamic> object(dynamic raw) {
    if (raw is! Map) return {};
    var value = Map<String, dynamic>.from(raw);
    for (var depth = 0; depth < 5; depth++) {
      final data = value['data'];
      if (data is Map) {
        value = Map<String, dynamic>.from(data);
        continue;
      }
      final nested = [
        'place',
        'article',
        'trip',
        'voucher',
        'profile',
        'user',
      ].where((key) => value[key] is Map && value['id'] == null).firstOrNull;
      if (nested != null && value.length <= 4) {
        value = Map<String, dynamic>.from(value[nested] as Map);
        continue;
      }
      break;
    }
    return value;
  }

  static List<Map<String, dynamic>> items(dynamic raw) {
    dynamic value = raw;
    for (var depth = 0; depth < 6; depth++) {
      if (value is List) {
        return value
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (value is! Map) return [];
      final key = [
        'data',
        'places',
        'articles',
        'trips',
        'vouchers',
        'notifications',
        'reviews',
        'items',
        'results',
        'photos',
        'locations',
        'favorites',
        'areas',
        'types',
        'vibes',
        'categories',
      ].where((key) => value[key] is List || value[key] is Map).firstOrNull;
      if (key == null) return [];
      value = value[key];
    }
    return [];
  }
}
