abstract class AccountPreferencesRepository {
  bool get trackingConsent;
  Future<void> setTrackingConsent(bool value);
}
