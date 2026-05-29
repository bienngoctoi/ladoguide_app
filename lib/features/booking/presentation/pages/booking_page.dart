import 'package:flutter/material.dart';

import '../../../../core/widgets/app_components.dart';

class BookingPage extends StatelessWidget {
  const BookingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: EmptyStateWidget(
        message: 'Booking history và tạo booking sẽ triển khai ở bước tiếp theo.',
      ),
    );
  }
}
