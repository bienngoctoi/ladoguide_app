import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/api_payload.dart';
import '../bloc/discovery_bloc.dart';
import '../bloc/discovery_event.dart';
import '../bloc/discovery_state.dart';
import '../bloc/topic_places_bloc.dart';
import '../bloc/topic_places_event.dart';
import '../bloc/topic_places_state.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../widgets/discovery_view.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../catalog/presentation/helpers/catalog_helpers.dart';
import '../../../catalog/presentation/pages/article_pages.dart';
import '../../../catalog/presentation/pages/place_detail_page.dart';
import '../../../catalog/presentation/widgets/place_card.dart';

class GlobalSearchPage extends StatefulWidget {
  const GlobalSearchPage({super.key});
  @override
  State<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends State<GlobalSearchPage> {
  final query = TextEditingController();
  Timer? debounce;
  late final DiscoveryBloc bloc;
  @override
  void initState() {
    super.initState();
    bloc = sl<DiscoveryBloc>();
  }

  @override
  void dispose() {
    debounce?.cancel();
    query.dispose();
    bloc.close();
    super.dispose();
  }

  void search() {
    final text = query.text.trim();
    if (text.isNotEmpty) bloc.add(SearchRequested(text));
  }

  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Tìm trong Ladoguide',
    child: BlocBuilder<DiscoveryBloc, DiscoveryState>(
      bloc: bloc,
      builder: (context, state) {
        final loading = state.status == DiscoveryStatus.loading;
        final error = state.message;
        final result = state.data == null
            ? null
            : ApiPayload.object(state.data);
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextField(
              controller: query,
              decoration: const InputDecoration(
                labelText: 'Địa điểm, cẩm nang hoặc khu vực',
                prefixIcon: Icon(Icons.search),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) {
                debounce?.cancel();
                search();
              },
              onChanged: (_) {
                debounce?.cancel();
                bloc.invalidateSearch();
                debounce = Timer(const Duration(milliseconds: 400), search);
              },
            ),
            const SizedBox(height: 24),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              LadoEmpty(
                title: 'Chưa tìm được nội dung',
                message: error,
                onRetry: search,
              ),
            if (result != null && !loading && error == null) ...[
              for (final group in ['places', 'articles', 'areas', 'types'])
                ..._group(group, result),
              if ([
                'places',
                'articles',
                'areas',
                'types',
              ].every((key) => ApiPayload.items(result[key]).isEmpty))
                const LadoEmpty(
                  title: 'Chưa tìm thấy nội dung phù hợp',
                  message: 'Thử một từ khóa khác.',
                ),
            ] else if (!loading && error == null)
              const LadoEmpty(
                title: 'Tìm một nơi, một câu chuyện',
                message: 'Nhập từ khóa để tìm địa điểm, cẩm nang và khu vực.',
              ),
          ],
        );
      },
    ),
  );
  List<Widget> _group(String group, Map<String, dynamic> result) {
    final values = ApiPayload.items(result[group]);
    if (values.isEmpty) return [];
    final title = {
      'places': 'Địa điểm',
      'articles': 'Cẩm nang',
      'areas': 'Khu vực',
      'types': 'Loại hình',
    }[group]!;
    return [
      LadoSection(title: title),
      ...values.map(
        (value) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(itemTitle(value)),
          trailing: const Icon(Icons.arrow_forward),
          onTap: () => ladoOpen(context, switch (group) {
            'places' => PlaceDetailPage(id: itemId(value)),
            'articles' => ArticleDetailPage(id: itemId(value)),
            _ => TopicPlacesPage(group: group, topic: value),
          }),
        ),
      ),
    ];
  }
}

class TopicDirectoryPage extends StatelessWidget {
  const TopicDirectoryPage({super.key});
  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Khu vực & chủ đề',
    child: DiscoveryView(
      event: const TopicsRequested(),
      builder: (context, raw) {
        final data = ApiPayload.object(raw);
        return ListView(
          padding: const EdgeInsets.all(24),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const Text(
              'Tìm địa điểm theo khu vực, loại hình hoặc cảm hứng của chuyến đi.',
            ),
            for (final group in ['areas', 'types', 'vibes']) ...[
              LadoSection(
                title: {
                  'areas': 'Khu vực',
                  'types': 'Loại hình',
                  'vibes': 'Cảm hứng',
                }[group]!,
              ),
              ..._topics(ApiPayload.items(data[group])).map(
                (topic) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(itemTitle(topic)),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => ladoOpen(
                    context,
                    TopicPlacesPage(group: group, topic: topic),
                  ),
                ),
              ),
            ],
            if ([
              'areas',
              'types',
              'vibes',
            ].every((key) => ApiPayload.items(data[key]).isEmpty))
              const LadoEmpty(title: 'Chưa có danh mục để hiển thị'),
          ],
        );
      },
    ),
  );
  Iterable<Map<String, dynamic>> _topics(
    List<Map<String, dynamic>> list,
  ) sync* {
    for (final item in list) {
      yield item;
      yield* _topics(ApiPayload.items(item['children']));
    }
  }
}

class TopicPlacesPage extends StatefulWidget {
  const TopicPlacesPage({super.key, required this.group, required this.topic});
  final String group;
  final Map<String, dynamic> topic;
  @override
  State<TopicPlacesPage> createState() => _TopicPlacesPageState();
}

class _TopicPlacesPageState extends State<TopicPlacesPage> {
  late final TopicPlacesBloc bloc;
  @override
  void initState() {
    super.initState();
    bloc = TopicPlacesBloc(
      sl<DiscoveryRepository>(),
      group: widget.group,
      topic: widget.topic,
    )..add(const TopicPlacesRequested());
  }

  @override
  void dispose() {
    bloc.close();
    super.dispose();
  }

  Future<void> load({bool next = false}) async {
    bloc.add(TopicPlacesRequested(next: next));
    await bloc.stream.firstWhere(
      (state) =>
          state.status != TopicPlacesStatus.loading && !state.loadingMore,
    );
  }

  @override
  Widget build(BuildContext context) => LadoPage(
    title: itemTitle(widget.topic),
    child: BlocBuilder<TopicPlacesBloc, TopicPlacesState>(
      bloc: bloc,
      builder: (context, state) {
        final places = state.places;
        final error = state.message;
        final loading =
            state.status == TopicPlacesStatus.initial ||
            state.status == TopicPlacesStatus.loading;
        final more = state.loadingMore;
        final hasMore = state.hasMore;
        return RefreshIndicator(
          onRefresh: () => load(),
          child: ListView(
            padding: const EdgeInsets.all(24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (loading)
                const Center(child: CircularProgressIndicator())
              else if (error != null && places.isEmpty)
                LadoEmpty(
                  title: 'Chưa tải được địa điểm',
                  message: error,
                  onRetry: () => load(),
                )
              else if (places.isEmpty)
                const LadoEmpty(title: 'Chưa có địa điểm trong danh mục này')
              else
                ...places.map((p) => PlaceCard(place: p)),
              if (error != null && places.isNotEmpty)
                LadoEmpty(
                  title: 'Chưa tải được nội dung tiếp theo',
                  message: error,
                  onRetry: () => load(next: state.failedLoadMore),
                ),
              if (hasMore && !loading && error == null)
                OutlinedButton(
                  onPressed: more ? null : () => load(next: true),
                  child: Text(more ? 'Đang tải…' : 'Xem thêm địa điểm'),
                ),
            ],
          ),
        );
      },
    ),
  );
}
