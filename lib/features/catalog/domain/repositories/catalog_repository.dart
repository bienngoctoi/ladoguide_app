/// Catalog operations available to presentation without transport dependencies.
abstract class CatalogRepository {
  Future<dynamic> featuredPlaces(Map<String, dynamic> query);
  Future<dynamic> premiumPlaces(Map<String, dynamic> query);
  Future<dynamic> place(String id);
  Future<dynamic> placeBySlug(String slug);
  Future<dynamic> favorites(Map<String, dynamic> query);
  Future<dynamic> removeFavorite(String id);
  Future<dynamic> addFavorite(Map<String, dynamic> data);
  Future<dynamic> articles(Map<String, dynamic> query);
  Future<dynamic> article(String id);
  Future<dynamic> articleBySlug(String slug);
  Future<dynamic> categories();
  Future<dynamic> areas();
  Future<dynamic> types();
  Future<dynamic> vibes();
  Future<dynamic> vouchers(Map<String, dynamic> query);
  Future<dynamic> savedVouchers(Map<String, dynamic> query);
  Future<dynamic> voucher(String id);
  Future<dynamic> toggleVoucher(String id);
  Future<dynamic> reviews(Map<String, dynamic> query);
  Future<dynamic> myReviews(Map<String, dynamic> query);
  Future<dynamic> placeReviews(String id, Map<String, dynamic> query);
  Future<dynamic> deleteReview(String id);
  Future<dynamic> createReview(Map<String, dynamic> data);
  Future<dynamic> updateReview(String id, Map<String, dynamic> data);
  Future<dynamic> reviewStatistics();
  Future<dynamic> mapPlaces(Map<String, dynamic> query);
  Future<dynamic> mapClusters(Map<String, dynamic> query);
  Future<dynamic> mapPlace(String id);
  Future<dynamic> mapRadius(Map<String, dynamic> query);
  Future<dynamic> nearbyPlaces(Map<String, dynamic> query);
  Future<dynamic> resolveGoogleMaps(Map<String, dynamic> data);
  Future<dynamic> geocodeAddress(Map<String, dynamic> query);
  Future<dynamic> reverseGeocode(Map<String, dynamic> query);
  Future<dynamic> mapRoute(Map<String, dynamic> query);
}
