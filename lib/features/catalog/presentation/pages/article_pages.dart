import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/catalog_bloc.dart';
import '../bloc/catalog_state.dart';
import '../bloc/catalog_event.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../helpers/catalog_helpers.dart';
import '../widgets/catalog_detail_view.dart';
import '../bloc/catalog_detail_event.dart';

class ArticleListPage extends StatefulWidget {
  const ArticleListPage({super.key});
  @override
  State<ArticleListPage> createState() => _ArticleListPageState();
}

class _ArticleListPageState extends State<ArticleListPage> {
  final _search = TextEditingController();
  final _repository = sl<CatalogRepository>();
  Timer? _debounce;
  List<Map<String, dynamic>> get _categories =>
      _bloc.state.filters['categories'] ?? const [];
  String? _category;

  late final CatalogBloc _bloc = CatalogBloc(
    _repository,
    resource: CatalogResource.articles,
  );
  List<Map<String, dynamic>> get _articles => _bloc.state.items;
  bool get _loading =>
      _bloc.state.status == CatalogStatus.initial ||
      _bloc.state.status == CatalogStatus.loading;
  bool get _more => _bloc.state.loadingMore;
  bool get _hasMore => _bloc.state.hasMore;
  String? get _error => _bloc.state.message;
  @override
  void initState() {
    super.initState();
    _load();
    _loadCategories();
  }

  void _loadCategories() => _bloc.add(const CatalogFiltersRequested());

  @override
  void dispose() {
    _search.dispose();
    _debounce?.cancel();

    _bloc.close();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    await _bloc.request({
      if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
      if (_category != null) 'category_id': _category,
    }, more: more);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<CatalogBloc, CatalogState>(
    bloc: _bloc,
    builder: (context, state) => LadoPage(
      title: 'Cẩm nang du lịch',
      subtitle: 'Bài viết và kinh nghiệm du lịch địa phương.',
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'Tìm bài viết…',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) {
                _debounce?.cancel();
                _bloc.invalidate();
                _debounce = Timer(const Duration(milliseconds: 400), _load);
              },
              onSubmitted: (_) {
                _debounce?.cancel();
                _load();
              },
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tất cả'),
                  selected: _category == null,
                  onSelected: (_) {
                    setState(() => _category = null);
                    _load();
                  },
                ),
                ..._categories.map(
                  (c) => ChoiceChip(
                    label: Text(itemTitle(c)),
                    selected: _category == itemId(c),
                    onSelected: (_) {
                      setState(() => _category = itemId(c));
                      _load();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null && _articles.isEmpty)
              LadoEmpty(
                title: 'Chưa tải được cẩm nang',
                message: _error,
                onRetry: _load,
              )
            else if (_articles.isEmpty)
              const LadoEmpty(
                title: 'Chưa có bài viết phù hợp',
                message: 'Thử tìm bằng từ khóa khác.',
              )
            else
              ..._articles.map(
                (article) => Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: LadoCard(
                    padding: EdgeInsets.zero,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ArticleDetailPage(id: itemId(article)),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                          child: LadoImage(
                            url: itemImage(article),
                            height: 220,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (field(article, [
                                'published_at',
                                'created_at',
                              ]).isNotEmpty)
                                Text(
                                  field(article, [
                                    'published_at',
                                    'created_at',
                                  ]),
                                  style: const TextStyle(
                                    color: LadoColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Text(
                                itemTitle(article),
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              if (field(article, [
                                'excerpt',
                                'summary',
                              ]).isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    field(article, ['excerpt', 'summary']),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              const SizedBox(height: 16),
                              const Row(
                                children: [
                                  Text(
                                    'Đọc bài viết',
                                    style: TextStyle(
                                      color: LadoColors.ink,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward, size: 18),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_error != null && _articles.isNotEmpty) Text(_error!),
            if (_hasMore && !_loading)
              OutlinedButton(
                onPressed: _more ? null : () => _load(more: true),
                child: Text(_more ? 'Đang tải…' : 'Xem thêm bài viết'),
              ),
          ],
        ),
      ),
    ),
  );
}

class ArticleDetailPage extends StatelessWidget {
  const ArticleDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Cẩm nang',
    child: CatalogDetailView(
      resource: CatalogDetailResource.article,
      id: id,
      builder: (context, raw) {
        final article = record(raw, 'article');
        final author = record(article['author']);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            if (itemImage(article) != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: LadoImage(url: itemImage(article), height: 300),
              ),
            const SizedBox(height: 24),
            Text(
              itemTitle(article),
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            Text(
              [
                field(author, ['name']),
                field(article, ['published_at', 'created_at']),
              ].where((s) => s.isNotEmpty).join(' · '),
              style: const TextStyle(color: LadoColors.muted),
            ),
            const SizedBox(height: 24),
            HtmlWidget(
              field(article, ['content', 'body', 'description', 'excerpt']),
              onTapUrl: (url) async {
                final uri = Uri.tryParse(url);
                if (uri == null || !['http', 'https'].contains(uri.scheme)) {
                  return false;
                }
                try {
                  return await launchUrl(
                    uri,
                    mode: LaunchMode.externalApplication,
                  );
                } catch (_) {
                  return false;
                }
              },
            ),
          ],
        );
      },
    ),
  );
}
