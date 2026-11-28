import 'package:dio/dio.dart';

import '../../../../core/base/api_payload.dart';
import '../../domain/entities/account_upload.dart';
import '../../domain/repositories/account_repository.dart';
import '../datasources/account_remote_data_source.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._remoteDataSource);
  final AccountRemoteDataSource _remoteDataSource;

  Future<dynamic> _read(Future<dynamic> request) async =>
      ApiPayload.validate(await request);
  String _path(dynamic value) => Uri.encodeComponent('$value');
  FormData _upload(AccountUpload value) => FormData()
    ..fields.addAll(value.fields)
    ..files.addAll(
      value.files.map(
        (entry) => MapEntry(
          entry.key,
          MultipartFile.fromBytes(
            entry.value.bytes,
            filename: entry.value.filename,
          ),
        ),
      ),
    );

  @override
  Future<dynamic> profile() => _read(_remoteDataSource.profile());
  @override
  Future<dynamic> publicProfile(String username) =>
      _read(_remoteDataSource.publicProfile(_path(username)));
  @override
  Future<dynamic> updateProfile(AccountUpload data) =>
      _read(_remoteDataSource.updateProfile(_upload(data)));
  @override
  Future<dynamic> collection(String collection, {int page = 1}) =>
      _read(_remoteDataSource.collection(_path(collection), page, 20));
  @override
  Future<dynamic> removeFavorite(dynamic id) =>
      _read(_remoteDataSource.removeFavorite(_path(id)));
  @override
  Future<dynamic> updateReview(dynamic id, Map<String, dynamic> data) =>
      _read(_remoteDataSource.updateReview(_path(id), data));
  @override
  Future<dynamic> deleteReview(dynamic id) =>
      _read(_remoteDataSource.deleteReview(_path(id)));
  @override
  Future<dynamic> readNotification(dynamic id) =>
      _read(_remoteDataSource.readNotification(_path(id)));
  @override
  Future<dynamic> readAllNotifications() =>
      _read(_remoteDataSource.readAllNotifications());
  @override
  Future<dynamic> deleteNotification(dynamic id) =>
      _read(_remoteDataSource.deleteNotification(_path(id)));
  @override
  Future<dynamic> deleteAllNotifications() =>
      _read(_remoteDataSource.deleteAllNotifications());
  @override
  Future<dynamic> toggleVoucher(dynamic id) =>
      _read(_remoteDataSource.toggleVoucher(_path(id)));
  @override
  Future<dynamic> claim(Map<String, dynamic> data) =>
      _read(_remoteDataSource.claim(data));
  @override
  Future<dynamic> submitPlace(AccountUpload data) =>
      _read(_remoteDataSource.submitPlace(_upload(data)));
  @override
  Future<dynamic> profileViews() => _read(_remoteDataSource.profileViews());
  @override
  Future<dynamic> searchPlaces(String search) =>
      _read(_remoteDataSource.searchPlaces(search, 10));
  @override
  Future<dynamic> taxonomy(String taxonomy, {bool? withChildren}) =>
      _read(_remoteDataSource.taxonomy(_path(taxonomy), withChildren));
  @override
  Future<dynamic> resolveMapUrl(String url) =>
      _read(_remoteDataSource.resolveMapUrl({'url': url}));
  @override
  Future<dynamic> geocodeAddress(String address) =>
      _read(_remoteDataSource.geocodeAddress(address));
  @override
  Future<dynamic> subscribeNewsletter(String email) =>
      _read(_remoteDataSource.subscribeNewsletter({'email': email}));
}
