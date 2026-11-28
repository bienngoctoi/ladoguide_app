import 'package:flutter/material.dart';
import '../features/home/presentation/pages/main_page.dart';
import '../features/catalog/presentation/pages/place_detail_page.dart';
import '../features/catalog/presentation/pages/article_pages.dart';
import '../features/catalog/presentation/pages/map_page.dart';
import '../features/catalog/presentation/pages/voucher_pages.dart';
import '../features/trips/presentation/pages/trips_page.dart';
import '../features/trips/presentation/pages/trip_detail_page.dart';
import '../features/booking/presentation/pages/booking_page.dart';
import '../features/home/presentation/pages/weather_page.dart';
import '../core/design/app_design.dart';

class AppRouter {
  static const home = '/';
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final uri = Uri.tryParse(settings.name ?? '/');
    final path = uri?.path ?? '/';
    final argument = settings.arguments;
    final id = argument is String
        ? argument
        : argument is Map
        ? '${argument['id'] ?? ''}'
        : uri?.queryParameters['id'] ?? '';
    final page = switch (path) {
      '/' => const MainPage(),
      '/place' when id.isNotEmpty => PlaceDetailPage(id: id),
      '/article' when id.isNotEmpty => ArticleDetailPage(id: id),
      '/articles' => const ArticleListPage(),
      '/map' => const MapPage(),
      '/vouchers' => const VoucherListPage(),
      '/trips' => const TripsPage(),
      '/trip' when id.isNotEmpty => TripDetailPage(id: id),
      '/booking' => const BookingPage(),
      '/weather' => const WeatherPage(),
      _ => const LadoPage(
        title: 'Không tìm thấy trang',
        child: LadoEmpty(
          title: 'Đường dẫn này chưa đúng',
          message: 'Quay lại trang trước để tiếp tục chuyến đi.',
        ),
      ),
    };
    return MaterialPageRoute<dynamic>(settings: settings, builder: (_) => page);
  }
}
