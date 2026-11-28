import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/catalog_bloc.dart';
import '../bloc/catalog_state.dart';
import '../bloc/catalog_event.dart';
import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../helpers/catalog_helpers.dart';
import '../widgets/catalog_detail_view.dart';
import '../bloc/catalog_detail_event.dart';
import '../bloc/catalog_detail_bloc.dart';
import '../bloc/catalog_detail_state.dart';

class ReviewListPage extends StatefulWidget {
  const ReviewListPage({super.key, this.placeId, this.mine = false});
  final String? placeId;
  final bool mine;
  @override
  State<ReviewListPage> createState() => _ReviewListPageState();
}

class _ReviewListPageState extends State<ReviewListPage> {
  final _repository = sl<CatalogRepository>();

  int _rating = 0;
  String? _tag;
  List<Map<String, dynamic>> get _tags =>
      _bloc.state.filters['vibes'] ?? const [];
  late final CatalogBloc _bloc = CatalogBloc(
    _repository,
    resource: widget.mine
        ? CatalogResource.myReviews
        : widget.placeId != null
        ? CatalogResource.placeReviews
        : CatalogResource.reviews,
    placeId: widget.placeId,
  );
  List<Map<String, dynamic>> get _reviews => _bloc.state.items;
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
    _loadTags();
  }

  void _loadTags() => _bloc.add(const CatalogFiltersRequested());

  Future<void> _load({bool more = false}) async {
    if (widget.mine && !await requireCatalogLogin()) {
      if (mounted) {
        _bloc.add(
          const CatalogAccessDenied('Đăng nhập để xem đánh giá của bạn.'),
        );
      }
      return;
    }
    if (!mounted) return;
    await _bloc.request({
      if (_rating != 0) 'rating': _rating,
      if (_tag != null) 'experience_tag': _tag,
    }, more: more);
  }

  Future<void> _delete(Map<String, dynamic> review) async {
    if (!await catalogConfirm(
          context,
          'Xóa đánh giá?',
          'Đánh giá này sẽ bị xóa vĩnh viễn.',
        ) ||
        !mounted) {
      return;
    }
    try {
      final event = CatalogReviewDeleted(itemId(review));
      _bloc.add(event);
      await event.completion.future;
      if (mounted) _load();
    } catch (e) {
      if (mounted) catalogMessage(context, ErrorMessage.from(e));
    }
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<CatalogBloc, CatalogState>(
    bloc: _bloc,
    builder: (context, state) => LadoPage(
      title: widget.mine ? 'Đánh giá của bạn' : 'Đánh giá địa điểm',
      actions: [
        if (widget.placeId == null && !widget.mine)
          IconButton(
            tooltip: 'Thống kê đánh giá',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReviewStatisticsPage()),
            ),
            icon: const Icon(Icons.insights_outlined),
          ),
        if (widget.placeId != null)
          IconButton(
            tooltip: 'Viết đánh giá',
            onPressed: () async {
              if (await requireCatalogLogin() && context.mounted) {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReviewEditorPage(placeId: widget.placeId!),
                  ),
                );
                if (mounted) _load();
              }
            },
            icon: const Icon(Icons.edit_outlined),
          ),
      ],
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!widget.mine)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Tất cả'),
                    selected: _rating == 0,
                    onSelected: (_) {
                      setState(() => _rating = 0);
                      _load();
                    },
                  ),
                  for (var i = 5; i >= 1; i--)
                    ChoiceChip(
                      label: Text('$i sao'),
                      selected: _rating == i,
                      onSelected: (_) {
                        setState(() => _rating = i);
                        _load();
                      },
                    ),
                  ..._tags.map(
                    (tag) => FilterChip(
                      label: Text(itemTitle(tag)),
                      selected: _tag == itemId(tag),
                      onSelected: (v) {
                        setState(() => _tag = v ? itemId(tag) : null);
                        _load();
                      },
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              LadoEmpty(
                title: 'Chưa tải được đánh giá',
                message: _error,
                onRetry: _load,
              )
            else if (_reviews.isEmpty)
              const LadoEmpty(
                title: 'Chưa có đánh giá',
                message: 'Hãy là người đầu tiên chia sẻ trải nghiệm.',
              )
            else
              ..._reviews.map((review) {
                final user = record(review['user']);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LadoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.mine
                              ? itemTitle(record(review['place']))
                              : field(user, ['name', 'username'], 'Người dùng'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${field(review, ['rating'])} sao',
                          style: const TextStyle(color: LadoColors.ink),
                        ),
                        const SizedBox(height: 10),
                        Text(field(review, ['content', 'comment'])),
                        if (field(review, ['created_at']).isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              field(review, ['created_at']),
                              style: const TextStyle(
                                color: LadoColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        if (widget.mine)
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReviewEditorPage(
                                        placeId: field(review, [
                                          'place_id',
                                        ], itemId(record(review['place']))),
                                        review: review,
                                      ),
                                    ),
                                  );
                                  if (mounted) _load();
                                },
                                child: const Text('Chỉnh sửa'),
                              ),
                              TextButton(
                                onPressed: () => _delete(review),
                                child: const Text('Xóa'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              }),
            if (_hasMore && !_loading)
              OutlinedButton(
                onPressed: _more ? null : () => _load(more: true),
                child: Text(_more ? 'Đang tải…' : 'Xem thêm'),
              ),
          ],
        ),
      ),
    ),
  );
}

class ReviewEditorPage extends StatefulWidget {
  const ReviewEditorPage({super.key, required this.placeId, this.review});
  final String placeId;
  final Map<String, dynamic>? review;
  @override
  State<ReviewEditorPage> createState() => _ReviewEditorPageState();
}

class _ReviewEditorPageState extends State<ReviewEditorPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _content;
  int _rating = 5;
  late final CatalogDetailBloc _detailBloc = CatalogDetailBloc(
    sl<CatalogRepository>(),
  );
  bool get _busy => _detailBloc.state.busy;
  String? get _error => _detailBloc.state.message;
  final Set<int> _selected = {};
  List<Map<String, dynamic>> get _vibes =>
      records(_detailBloc.state.data, ['vibes']);
  @override
  void initState() {
    super.initState();
    _content = TextEditingController(
      text: field(widget.review ?? {}, ['content']),
    );
    _rating = int.tryParse('${widget.review?['rating']}') ?? 5;
    _loadVibes();
    final tags = widget.review?['experience_tags'];
    if (tags is List) {
      for (final t in tags) {
        final id = int.tryParse(t is Map ? '${t['id']}' : '$t');
        if (id != null) _selected.add(id);
      }
    }
  }

  void _loadVibes() =>
      _detailBloc.request(CatalogDetailRequested(CatalogDetailResource.vibes));

  @override
  void dispose() {
    _detailBloc.close();
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _busy) return;
    if (!await requireCatalogLogin() || !mounted) return;
    final data = {
      'rating': _rating,
      'content': _content.text.trim(),
      'experience_tags': _selected.toList(),
      if (widget.review == null)
        'place_id': int.tryParse(widget.placeId) ?? widget.placeId,
    };
    final saved = await _detailBloc.request(
      CatalogReviewSaved(
        data,
        id: widget.review == null ? null : itemId(widget.review!),
      ),
    );
    if (saved == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<CatalogDetailBloc, CatalogDetailState>(
    bloc: _detailBloc,
    builder: (context, state) => LadoPage(
      title: widget.review == null ? 'Viết đánh giá' : 'Sửa đánh giá',
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Chia sẻ trải nghiệm của bạn',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Wrap(
              children: List.generate(
                5,
                (i) => IconButton(
                  tooltip: '${i + 1} sao',
                  onPressed: _busy
                      ? null
                      : () => setState(() => _rating = i + 1),
                  icon: Icon(
                    i < _rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: LadoColors.ink,
                    size: 36,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _content,
              maxLines: 8,
              maxLength: 5000,
              decoration: const InputDecoration(
                labelText: 'Trải nghiệm của bạn',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  (v?.trim().length ?? 0) < (widget.review == null ? 2 : 10)
                  ? 'Chia sẻ ít nhất ${widget.review == null ? 2 : 10} ký tự.'
                  : null,
            ),
            const SizedBox(height: 16),
            if (_vibes.isNotEmpty) const Text('Cảm hứng của chuyến đi'),
            Wrap(
              spacing: 8,
              children: _vibes.map((vibe) {
                final id = int.tryParse(itemId(vibe));
                return FilterChip(
                  label: Text(itemTitle(vibe)),
                  selected: _selected.contains(id),
                  onSelected: _busy || id == null
                      ? null
                      : (value) => setState(() {
                          if (value) {
                            _selected.add(id);
                          } else {
                            _selected.remove(id);
                          }
                        }),
                );
              }).toList(),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Đang gửi…' : 'Gửi đánh giá'),
            ),
          ],
        ),
      ),
    ),
  );
}

class ReviewStatisticsPage extends StatelessWidget {
  const ReviewStatisticsPage({super.key});
  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Thống kê đánh giá',
    child: CatalogDetailView(
      resource: CatalogDetailResource.reviewStatistics,
      builder: (context, raw) {
        final stats = record(raw);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Tổng quan đánh giá',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            ...stats.entries
                .where((e) => e.value is num || e.value is String)
                .map(
                  (e) => ListTile(
                    title: Text(
                      {
                            'total_reviews': 'Tổng đánh giá',
                            'average_rating': 'Đánh giá trung bình',
                            'total_users': 'Người đóng góp',
                          }[e.key] ??
                          e.key.replaceAll('_', ' '),
                    ),
                    trailing: Text('${e.value}'),
                  ),
                ),
          ],
        );
      },
    ),
  );
}
