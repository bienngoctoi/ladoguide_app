import '../entities/account_upload.dart';

abstract class AccountRepository {
  Future<dynamic> profile();
  Future<dynamic> publicProfile(String username);
  Future<dynamic> updateProfile(AccountUpload data);
  Future<dynamic> collection(String collection, {int page = 1});
  Future<dynamic> removeFavorite(dynamic id);
  Future<dynamic> updateReview(dynamic id, Map<String, dynamic> data);
  Future<dynamic> deleteReview(dynamic id);
  Future<dynamic> readNotification(dynamic id);
  Future<dynamic> readAllNotifications();
  Future<dynamic> deleteNotification(dynamic id);
  Future<dynamic> deleteAllNotifications();
  Future<dynamic> toggleVoucher(dynamic id);
  Future<dynamic> claim(Map<String, dynamic> data);
  Future<dynamic> submitPlace(AccountUpload data);
  Future<dynamic> profileViews();
  Future<dynamic> searchPlaces(String search);
  Future<dynamic> taxonomy(String taxonomy, {bool? withChildren});
  Future<dynamic> resolveMapUrl(String url);
  Future<dynamic> geocodeAddress(String address);
  Future<dynamic> subscribeNewsletter(String email);
}
