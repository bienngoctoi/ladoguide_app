import '../entities/explore_page_result.dart';

abstract class ExploreRepository {
  Future<ExplorePageResult> search(Map<String, dynamic> query);
  Future<List<Map<String, dynamic>>> suggestions(String keyword);
  Future<List<Map<String, dynamic>>> areas();
  Future<List<Map<String, dynamic>>> types();
  Future<List<Map<String, dynamic>>> vibes();
}
