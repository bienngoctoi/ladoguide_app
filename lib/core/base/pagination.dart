/// Pagination metadata shared by feature repositories and blocs.
class Pagination {
  static bool hasNext(dynamic raw, int page, int count, [int perPage = 12]) {
    if (raw is Map) {
      final meta = raw['meta'];
      if (meta is Map && meta['last_page'] != null) {
        return page < (int.tryParse('${meta['last_page']}') ?? page);
      }
      if (raw.containsKey('last_page')) {
        return page < (int.tryParse('${raw['last_page']}') ?? page);
      }
      if (raw.containsKey('next_page_url')) return raw['next_page_url'] != null;
      if (raw['links'] is Map && (raw['links'] as Map).containsKey('next')) {
        return (raw['links'] as Map)['next'] != null;
      }
      if (raw['data'] is Map) {
        return hasNext(raw['data'], page, count, perPage);
      }
    }
    return count >= perPage;
  }
}
