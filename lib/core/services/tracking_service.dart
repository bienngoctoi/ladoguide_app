import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/datasources/tracking_remote_data_source.dart';

/// Behavioral events are opt-in. Backend automation webhooks remain server-side.
class TrackingService {
  TrackingService(this._remoteDataSource, this._preferences);
  final TrackingRemoteDataSource _remoteDataSource;
  final SharedPreferences _preferences;
  String? _session;
  Future<void> track(
    String event, {
    String? placeId,
    Map<String, dynamic>? metadata,
  }) async {
    if (!(_preferences.getBool('tracking_consent') ?? false)) return;
    const allowed = {
      'page_view',
      'view_location',
      'click_phone',
      'click_map',
      'search',
      'favorite',
      'share',
      'scroll_depth',
      'time_on_page',
      'bounce',
    };
    if (!allowed.contains(event)) return;
    _session ??=
        '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';
    var visitor = _preferences.getString('tracking_visitor_id');
    if (visitor == null) {
      visitor = 'visitor-${Random.secure().nextInt(1 << 30)}';
      await _preferences.setString('tracking_visitor_id', visitor);
    }
    final payload = {
      'user_id': visitor,
      'session_id': _session,
      'event': event,
      if (placeId != null) 'location_id': int.tryParse(placeId),
      if (metadata != null) 'metadata': metadata,
      'timestamp': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    };
    try {
      await _remoteDataSource.track(payload);
    } catch (_) {
      /* Analytics must not block travel flows. */
    }
  }

  Future<void> batch(List<Map<String, dynamic>> events) async {
    if (!(_preferences.getBool('tracking_consent') ?? false) ||
        events.isEmpty) {
      return;
    }
    // Callers provide already validated event payloads, never credentials.
    try {
      await _remoteDataSource.batch({'events': events});
    } catch (_) {
      /* Best effort only. */
    }
  }
}
