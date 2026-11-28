import 'package:shared_preferences/shared_preferences.dart';

class AccountPreferencesLocalDataSource {
  AccountPreferencesLocalDataSource(this.preferences);
  final SharedPreferences preferences;
  static const trackingConsentKey = 'tracking_consent';
  bool get trackingConsent => preferences.getBool(trackingConsentKey) ?? false;
  Future<void> setTrackingConsent(bool value) async {
    if (!await preferences.setBool(trackingConsentKey, value)) {
      throw StateError('Không lưu được lựa chọn.');
    }
  }
}
