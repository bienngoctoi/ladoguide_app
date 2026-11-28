export 'catalog_pagination.dart';

import 'package:flutter/material.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/services/bottom_sheet_service.dart';
import '../../../../core/services/tracking_service.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

String field(
  Map<String, dynamic> value,
  List<String> keys, [
  String fallback = '',
]) {
  for (final key in keys) {
    final item = value[key];
    if (item is String && item.trim().isNotEmpty) return item;
    if (item is num) return item.toString();
  }
  return fallback;
}

String itemTitle(Map<String, dynamic> value) =>
    field(value, ['title', 'name', 'label'], 'Chưa có tên');
String itemId(Map<String, dynamic> value) => field(value, ['id', 'slug']);
String? itemImage(Map<String, dynamic> value) {
  final image = field(value, [
    'thumbnail_url',
    'thumbnail',
    'image_url',
    'cover_image',
    'image',
    'cover',
  ]);
  return image.isEmpty ? null : image;
}

Map<String, dynamic> record(dynamic raw, [String? key]) {
  var value = ApiPayload.object(raw);
  if (key != null && value[key] is Map) {
    return Map<String, dynamic>.from(value[key] as Map);
  }
  if (value['data'] is Map) {
    value = Map<String, dynamic>.from(value['data'] as Map);
    if (key != null && value[key] is Map) {
      return Map<String, dynamic>.from(value[key] as Map);
    }
  }
  return value;
}

List<Map<String, dynamic>> records(
  dynamic raw, [
  List<String> keys = const [],
]) {
  if (raw is List) {
    return raw
        .whereType<Map>()
        .map((v) => Map<String, dynamic>.from(v))
        .toList();
  }
  if (raw is Map) {
    for (final key in [...keys, 'data', 'items', 'results']) {
      if (raw[key] is List || raw[key] is Map) {
        final result = records(raw[key], keys);
        if (result.isNotEmpty || raw[key] is List) return result;
      }
    }
  }
  return [];
}

Future<bool> requireCatalogLogin() async {
  if (sl<AuthBloc>().state.status == AuthStatus.authenticated) return true;
  await sl<BottomSheetService>().showLoginBottomSheet();
  return sl<AuthBloc>().state.status == AuthStatus.authenticated;
}

void catalogMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> catalogConfirm(
  BuildContext context,
  String title,
  String description,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    ) ??
    false;

void catalogTrack(
  String event, {
  String? placeId,
  Map<String, dynamic>? metadata,
}) {
  if (sl.isRegistered<TrackingService>()) {
    sl<TrackingService>().track(event, placeId: placeId, metadata: metadata);
  }
}
