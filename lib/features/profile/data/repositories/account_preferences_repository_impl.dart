import '../../domain/repositories/account_preferences_repository.dart';
import '../datasources/account_preferences_local_data_source.dart';

class AccountPreferencesRepositoryImpl implements AccountPreferencesRepository {
  AccountPreferencesRepositoryImpl(this._localDataSource);
  final AccountPreferencesLocalDataSource _localDataSource;
  @override
  bool get trackingConsent => _localDataSource.trackingConsent;
  @override
  Future<void> setTrackingConsent(bool value) =>
      _localDataSource.setTrackingConsent(value);
}
