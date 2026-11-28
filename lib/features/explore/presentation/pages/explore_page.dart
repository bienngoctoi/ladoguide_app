import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/explore_bloc.dart';
import '../bloc/explore_event.dart';
import '../bloc/explore_state.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../catalog/presentation/helpers/catalog_helpers.dart';
import '../../../catalog/presentation/pages/article_pages.dart';
import '../../../catalog/presentation/pages/map_page.dart';
import '../../../catalog/presentation/pages/voucher_pages.dart';
import '../../../catalog/presentation/pages/collection_pages.dart';
import '../../../catalog/presentation/pages/review_pages.dart';
import '../../../catalog/presentation/widgets/place_card.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});
  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _search = TextEditingController();
  late final ExploreBloc _bloc;
  Timer? _debounce;
  String? _area, _type, _vibe;
  String _sort = 'created_at';
  int _rating = 0;
  bool get _loading =>
      _bloc.state.status == ExploreStatus.initial ||
      _bloc.state.status == ExploreStatus.loading;
  bool get _more => _bloc.state.loadingMore;
  bool get _hasMore => _bloc.state.hasMore;
  String? get _error => _bloc.state.message;
  String? get _suggestionError => _bloc.state.suggestionError;
  String? get _taxonomyError => _bloc.state.taxonomyError;
  List<Map<String, dynamic>> get _places => _bloc.state.places;
  List<Map<String, dynamic>> get _suggestions => _bloc.state.suggestions;
  List<Map<String, dynamic>> get _areas => _bloc.state.areas;
  List<Map<String, dynamic>> get _types => _bloc.state.types;
  List<Map<String, dynamic>> get _vibes => _bloc.state.vibes;

  @override
  void initState() {
    super.initState();
    _bloc = sl<ExploreBloc>();
    _load();
    _loadTaxonomy();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _bloc.close();
    super.dispose();
  }

  void _loadTaxonomy() => _bloc.add(const ExploreTaxonomyRequested());

  Map<String, dynamic> _query(int page) => {
    if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
    if (_area != null) 'area_id': _area,
    if (_type != null) 'type_id': _type,
    if (_vibe != null) 'vibe_id': _vibe,
    if (_rating > 0) 'min_rating': _rating,
    'sort_by': _sort,
    'sort_order': _sort == 'title' ? 'asc' : 'desc',
    'per_page': 12,
    'page': page,
  };

  Future<void> _load({bool more = false}) async {
    if (more && (_more || !_hasMore || _loading)) return;
    final page = more ? _bloc.state.page + 1 : 1;
    if (!more && _search.text.trim().isNotEmpty) {
      catalogTrack('search', metadata: {'query': _search.text.trim()});
    }
    final completed = _bloc.stream.firstWhere(
      (state) =>
          state.status != ExploreStatus.initial &&
          state.status != ExploreStatus.loading &&
          !state.loadingMore,
    );
    _bloc.add(ExploreRequested(_query(page), more: more));
    await completed;
  }

  void _onSearch(String keyword) {
    _debounce?.cancel();
    _bloc.invalidateSearch();
    _bloc.add(const ExploreSuggestionsRequested(''));
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _bloc.add(ExploreSuggestionsRequested(keyword));
      _load();
    });
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) => BlocBuilder<ExploreBloc, ExploreState>(
    bloc: _bloc,
    builder: (context, state) => LadoPage(
      title: 'Khám phá',
      subtitle: 'Tìm địa điểm theo khu vực, loại hình và đánh giá.',
      actions: [
        IconButton(
          tooltip: 'Mở bản đồ',
          onPressed: () => _open(const MapPage()),
          icon: const Icon(Icons.map_outlined),
        ),
      ],
      child: RefreshIndicator(
        onRefresh: () => _load(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextField(
              controller: _search,
              onChanged: _onSearch,
              onSubmitted: (_) {
                _debounce?.cancel();
                _load();
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Tìm địa điểm, trải nghiệm…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Xóa tìm kiếm',
                  onPressed: () {
                    _search.clear();
                    _onSearch('');
                  },
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
            if (_suggestions.isNotEmpty)
              LadoCard(
                child: Column(
                  children: _suggestions
                      .take(5)
                      .map(
                        (suggestion) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.north_west),
                          title: Text(itemTitle(suggestion)),
                          onTap: () {
                            _search.text = itemTitle(suggestion);
                            _bloc.add(const ExploreSuggestionsRequested(''));
                            _load();
                          },
                        ),
                      )
                      .toList(),
                ),
              ),
            if (_suggestionError != null)
              Text(
                'Gợi ý tìm kiếm: $_suggestionError',
                style: const TextStyle(color: LadoColors.muted),
              ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _filter('Khu vực', _areas, _area, (v) => _area = v),
                _filter('Loại hình', _types, _type, (v) => _type = v),
                _filter('Cảm hứng', _vibes, _vibe, (v) => _vibe = v),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _rating,
                    decoration: const InputDecoration(labelText: 'Đánh giá'),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Tất cả')),
                      DropdownMenuItem(value: 3, child: Text('Từ 3 sao')),
                      DropdownMenuItem(value: 4, child: Text('Từ 4 sao')),
                      DropdownMenuItem(value: 5, child: Text('5 sao')),
                    ],
                    onChanged: (v) {
                      setState(() => _rating = v ?? 0);
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _sort,
                    decoration: const InputDecoration(labelText: 'Sắp xếp'),
                    items: const [
                      DropdownMenuItem(
                        value: 'created_at',
                        child: Text('Mới nhất'),
                      ),
                      DropdownMenuItem(
                        value: 'average_rating',
                        child: Text('Đánh giá cao'),
                      ),
                      DropdownMenuItem(value: 'title', child: Text('Tên A–Z')),
                    ],
                    onChanged: (v) {
                      setState(() => _sort = v ?? 'created_at');
                      _load();
                    },
                  ),
                ),
              ],
            ),
            if (_taxonomyError != null)
              TextButton.icon(
                onPressed: _loadTaxonomy,
                icon: const Icon(Icons.refresh),
                label: const Text('Chưa tải được bộ lọc. Thử lại'),
              ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('Nổi bật'),
                  avatar: const Icon(Icons.auto_awesome_outlined),
                  onPressed: () => _open(const PlaceCollectionPage()),
                ),
                ActionChip(
                  label: const Text('Premium'),
                  avatar: const Icon(Icons.verified_outlined),
                  onPressed: () =>
                      _open(const PlaceCollectionPage(premium: true)),
                ),
                ActionChip(
                  label: const Text('Đánh giá cộng đồng'),
                  avatar: const Icon(Icons.rate_review_outlined),
                  onPressed: () => _open(const ReviewListPage()),
                ),
                ActionChip(
                  label: const Text('Bản đồ & lân cận'),
                  avatar: const Icon(Icons.explore_outlined),
                  onPressed: () => _open(const MapPage()),
                ),
                ActionChip(
                  label: const Text('Cẩm nang'),
                  avatar: const Icon(Icons.auto_stories_outlined),
                  onPressed: () => _open(const ArticleListPage()),
                ),
                ActionChip(
                  label: const Text('Ưu đãi'),
                  avatar: const Icon(Icons.local_offer_outlined),
                  onPressed: () => _open(const VoucherListPage()),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _places.isEmpty)
              LadoEmpty(
                title: 'Chưa tải được địa điểm',
                message: _error,
                onRetry: () => _load(),
              )
            else if (_places.isEmpty)
              LadoEmpty(
                title: 'Chưa tìm thấy nơi phù hợp',
                message: 'Thử một từ khóa hoặc bộ lọc khác.',
                onRetry: () {
                  _search.clear();
                  setState(() {
                    _area = null;
                    _type = null;
                    _vibe = null;
                    _rating = 0;
                  });
                  _load();
                },
              )
            else
              ..._places.map((place) => PlaceCard(place: place)),
            if (!_loading && _error != null && _places.isNotEmpty)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (!_loading && _hasMore)
              OutlinedButton(
                onPressed: _more ? null : () => _load(more: true),
                child: Text(_more ? 'Đang tải…' : 'Xem thêm địa điểm'),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _filter(
    String title,
    List<Map<String, dynamic>> options,
    String? value,
    ValueChanged<String?> change,
  ) {
    final unique = <String, Map<String, dynamic>>{
      for (final option in options)
        if (itemId(option).isNotEmpty) itemId(option): option,
    };
    return SizedBox(
      width: 170,
      child: DropdownButtonFormField<String>(
        key: ValueKey('$title$value'),
        initialValue: unique.containsKey(value) ? value : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: title),
        items: [
          const DropdownMenuItem<String>(value: null, child: Text('Tất cả')),
          ...unique.entries.map(
            (entry) => DropdownMenuItem(
              value: entry.key,
              child: Text(
                itemTitle(entry.value),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
        onChanged: (v) {
          setState(() => change(v));
          _load();
        },
      ),
    );
  }
}
