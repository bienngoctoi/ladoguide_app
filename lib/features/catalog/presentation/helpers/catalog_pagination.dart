import '../../../../core/base/pagination.dart';

bool hasNextPage(dynamic raw, int page, int count, [int perPage = 12]) =>
    Pagination.hasNext(raw, page, count, perPage);
