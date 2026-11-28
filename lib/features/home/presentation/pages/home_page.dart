import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/api_payload.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../bloc/discovery_bloc.dart';
import '../bloc/discovery_event.dart';
import '../bloc/discovery_state.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../catalog/presentation/helpers/catalog_helpers.dart';
import '../../../catalog/presentation/pages/article_pages.dart';
import '../../../catalog/presentation/pages/map_page.dart';
import '../../../catalog/presentation/pages/voucher_pages.dart';
import '../../../catalog/presentation/widgets/place_card.dart';
import '../../../explore/presentation/pages/explore_page.dart';
import '../../../trips/presentation/pages/trips_page.dart';
import 'weather_page.dart';
import 'discovery_pages.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.onBookingRequested});
  final VoidCallback? onBookingRequested;
  void _open(BuildContext context, Widget page) => ladoOpen(context, page);
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.landscape_rounded, size: 32),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'ladoguide',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tìm trong Ladoguide',
                            onPressed: () =>
                                _open(context, const GlobalSearchPage()),
                            icon: const Icon(Icons.search),
                          ),
                          IconButton(
                            tooltip: 'Thời tiết chuyến đi',
                            onPressed: () =>
                                _open(context, const WeatherPage()),
                            icon: const Icon(Icons.wb_sunny_outlined),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      LayoutBuilder(
                        builder: (context, box) {
                          final wide = box.maxWidth >= 760;
                          final words = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Lâm Đồng, Việt Nam',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.labelLarge,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Semantics(
                                header: true,
                                child: Text(
                                  'Địa điểm & lịch trình\nở Lâm Đồng.',
                                  style: wide
                                      ? Theme.of(context).textTheme.displaySmall
                                            ?.copyWith(fontSize: 52)
                                      : Theme.of(
                                          context,
                                        ).textTheme.displaySmall,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Tìm nơi muốn đến. Lưu những chỗ yêu thích và sắp xếp chuyến đi của bạn.',
                              ),
                              const SizedBox(height: 24),
                              InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () =>
                                    _open(context, const ExplorePage()),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.search),
                                      SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'Tìm địa điểm, trải nghiệm…',
                                        ),
                                      ),
                                      Icon(Icons.arrow_forward, size: 20),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          );
                          final photo = ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Semantics(
                              image: true,
                              label: 'Đồi chè ở Đà Lạt',
                              child: Image.asset(
                                'assets/images/da-lat.jpg',
                                height: wide ? 350 : 220,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          );
                          final content = wide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(child: words),
                                    const SizedBox(width: 48),
                                    Expanded(child: photo),
                                  ],
                                )
                              : Column(children: [words, photo]);
                          return TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 500),
                            builder: (context, value, child) =>
                                Opacity(opacity: value, child: child),
                            child: content,
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionChip(
                            avatar: const Icon(Icons.map_outlined, size: 18),
                            label: const Text('Mở bản đồ'),
                            onPressed: () => _open(context, const MapPage()),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.route_outlined, size: 18),
                            label: const Text('Lập lịch trình'),
                            onPressed: () => _open(context, const TripsPage()),
                          ),
                          ActionChip(
                            avatar: const Icon(
                              Icons.auto_stories_outlined,
                              size: 18,
                            ),
                            label: const Text('Đọc cẩm nang'),
                            onPressed: () =>
                                _open(context, const ArticleListPage()),
                          ),
                          ActionChip(
                            avatar: const Icon(
                              Icons.local_offer_outlined,
                              size: 18,
                            ),
                            label: const Text('Xem ưu đãi'),
                            onPressed: () =>
                                _open(context, const VoucherListPage()),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _open(context, const TopicDirectoryPage()),
                        icon: const Icon(Icons.category_outlined),
                        label: const Text('Xem khu vực & chủ đề'),
                      ),
                      LadoSection(
                        title: 'Địa điểm nổi bật',
                        action: 'Tìm địa điểm',
                        onAction: () => _open(context, const ExplorePage()),
                      ),
                      _HomeFeed(
                        feed: HomeFeed.places,
                        builder: (context, items) => _PlaceGrid(items: items),
                      ),
                      LadoSection(
                        title: 'Cẩm nang du lịch',
                        action: 'Đọc cẩm nang',
                        onAction: () => _open(context, const ArticleListPage()),
                      ),
                      _HomeFeed(
                        feed: HomeFeed.articles,
                        builder: (context, items) => Column(
                          children: items
                              .take(3)
                              .map(
                                (article) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: LadoCard(
                                    onTap: () => _open(
                                      context,
                                      ArticleDetailPage(id: itemId(article)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.auto_stories_outlined,
                                          size: 28,
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                itemTitle(article),
                                                style: Theme.of(
                                                  context,
                                                ).textTheme.titleMedium,
                                              ),
                                              if (field(article, [
                                                'excerpt',
                                                'summary',
                                              ]).isNotEmpty)
                                                Text(
                                                  field(article, [
                                                    'excerpt',
                                                    'summary',
                                                  ]),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.arrow_forward,
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      LadoCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.route_outlined, size: 32),
                            const SizedBox(height: 16),
                            Text(
                              'Chuyến đi do bạn sắp xếp',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Gom địa điểm theo ngày, thêm giờ đến và tối ưu thứ tự di chuyển.',
                            ),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: () =>
                                  _open(context, const TripsPage()),
                              icon: const Icon(Icons.add),
                              label: const Text('Lập lịch trình'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'Ảnh Đà Lạt qua Wikimedia Commons · CC0',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _HomeFeed extends StatelessWidget {
  const _HomeFeed({required this.feed, required this.builder});
  final HomeFeed feed;
  final Widget Function(BuildContext, List<Map<String, dynamic>>) builder;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<DiscoveryBloc>()..add(FeedRequested(feed)),
    child: BlocBuilder<DiscoveryBloc, DiscoveryState>(
      builder: (context, state) {
        void reload() => context.read<DiscoveryBloc>().add(FeedRequested(feed));
        if (state.status == DiscoveryStatus.initial ||
            state.status == DiscoveryStatus.loading) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.status == DiscoveryStatus.failure) {
          return LadoEmpty(
            title: 'Chưa tải được nội dung',
            message: state.message,
            onRetry: reload,
          );
        }
        final items = ApiPayload.items(state.data);
        if (items.isEmpty) {
          return LadoEmpty(
            title: 'Chưa có nội dung',
            message: 'Nội dung mới sẽ xuất hiện tại đây.',
            onRetry: reload,
          );
        }
        return builder(context, items);
      },
    ),
  );
}

class _PlaceGrid extends StatelessWidget {
  const _PlaceGrid({required this.items});
  final List<Map<String, dynamic>> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final count = box.maxWidth >= 1000
          ? 3
          : box.maxWidth >= 650
          ? 2
          : 1;
      final width = (box.maxWidth - 20 * (count - 1)) / count;
      return Wrap(
        spacing: 20,
        children: items
            .take(6)
            .map(
              (p) => SizedBox(
                width: width,
                child: PlaceCard(place: p),
              ),
            )
            .toList(),
      );
    },
  );
}
