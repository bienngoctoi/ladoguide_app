import 'package:flutter/material.dart';

import '../../../../core/design/app_design.dart';
import '../../../trips/presentation/pages/trips_page.dart';

class BookingPage extends StatelessWidget {
  const BookingPage({super.key});

  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Chuẩn bị cho chuyến đi',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        LadoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.event_note_outlined,
                size: 44,
                color: LadoColors.accent,
              ),
              const SizedBox(height: 24),
              Text(
                'Đặt chỗ chưa được mở',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 14),
              const Text(
                'Ladoguide hiện hỗ trợ khám phá địa điểm và lên lịch trình. Bạn có thể xem thông tin liên hệ của từng địa điểm để chủ động trao đổi về dịch vụ.',
              ),
              const SizedBox(height: 20),
              Text(
                'Lưu những nơi muốn đến',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              const Text(
                'Tạo hành trình để sắp xếp các điểm dừng theo ngày. Một hành trình không xác nhận đặt phòng, đặt bàn hoặc thanh toán.',
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const TripsPage()),
                ),
                icon: const Icon(Icons.route_outlined),
                label: const Text('Khám phá hành trình'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
