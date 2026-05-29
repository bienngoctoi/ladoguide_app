import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/bottom_sheet_service.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<HomeBloc>()..add(HomeRequested()),
      child: AppScaffold(
        title: 'Ladoguide',
        actions: [
          IconButton(
            onPressed: () {
              final status = context.read<AuthBloc>().state.status;
              if (status == AuthStatus.unauthenticated) {
                sl<BottomSheetService>().showLoginBottomSheet();
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đi tới màn hình Booking')));
            },
            icon: const Icon(Icons.book_online_outlined),
          ),
        ],
        body: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) {
            if (state.status == HomeStatus.loading) return const AppLoading();
            if (state.status == HomeStatus.failure) {
              return AppErrorWidget(message: state.message ?? 'Error');
            }
            if (state.destinations.isEmpty) {
              return const EmptyStateWidget(message: 'Chưa có dữ liệu điểm đến');
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Khám phá Lâm Đồng', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
                const SizedBox(height: 12),
                SearchField(controller: TextEditingController()),
                const SizedBox(height: 12),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TagWidget(text: 'Lưu trú'),
                    TagWidget(text: 'Ăn uống'),
                    TagWidget(text: 'Cà phê'),
                    TagWidget(text: 'Vui chơi'),
                    TagWidget(text: 'Dịch vụ'),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionTitle(title: 'Nổi bật theo khu vực', action: 'Đà Lạt'),
                const SizedBox(height: 8),
                SizedBox(
                  height: 200,
                  child: PageView(
                    children: state.destinations.take(5).map((d) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            AppImage(url: d.imageUrl, height: 200),
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.black54],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 12,
                              child: Text(d.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),
                const _SectionTitle(title: 'Lịch trình nổi bật', action: 'Xem tất cả'),
                const SizedBox(height: 10),
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: state.destinations.length.clamp(0, 6),
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final d = state.destinations[index];
                      return SizedBox(
                        width: 220,
                        child: AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Lịch trình ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text(d.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                              const Spacer(),
                              const Text('3 ngày • 5 điểm'),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                const _SectionTitle(title: 'Địa điểm được đánh giá cao', action: 'Xem tất cả'),
                const SizedBox(height: 10),
                ...state.destinations.take(6).map((d) => AppCard(
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(width: 90, height: 90, child: AppImage(url: d.imageUrl, height: 90)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [RatingWidget(rating: d.rating), PriceWidget(price: d.price)],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 20),
                const _SectionTitle(title: 'Cẩm nang du lịch', action: 'Xem tất cả'),
                const SizedBox(height: 8),
                ...List.generate(
                  3,
                  (index) => const AppCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Bài viết nổi bật về trải nghiệm địa phương'),
                      subtitle: Text('Từ Ladoguide • Mobile optimized reading'),
                      trailing: Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Hành động cần đăng nhập', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: 'Đặt tour ngay',
                  onPressed: () => sl<BottomSheetService>().showLoginBottomSheet(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.action});

  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        TextButton(onPressed: () {}, child: Text(action)),
      ],
    );
  }
}
