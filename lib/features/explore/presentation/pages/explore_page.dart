import 'package:flutter/material.dart';

import '../../../../core/widgets/app_components.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Khám phá',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tìm theo khu vực, loại hình, mức giá và rating để ra kết quả nhanh hơn trên mobile.',
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SearchField(controller: _controller),
                const SizedBox(height: 12),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TagWidget(text: 'Đà Lạt'),
                    TagWidget(text: 'Ăn uống'),
                    TagWidget(text: 'Cà phê'),
                    TagWidget(text: 'Rating 4+'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const EmptyStateWidget(
            message: 'Tính năng tìm kiếm và lọc địa điểm đang được chuẩn bị.',
          ),
        ],
      ),
    );
  }
}
