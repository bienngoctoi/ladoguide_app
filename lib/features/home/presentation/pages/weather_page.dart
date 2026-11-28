import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/base/api_payload.dart';
import '../bloc/discovery_bloc.dart';
import '../bloc/discovery_event.dart';
import '../bloc/discovery_state.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key, this.placeId});
  final String? placeId;
  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  late final DiscoveryBloc bloc;
  void load() => bloc.add(WeatherRequested(placeId: widget.placeId));
  @override
  void initState() {
    super.initState();
    bloc = sl<DiscoveryBloc>();
    if (widget.placeId != null) load();
  }

  @override
  void dispose() {
    bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Thời tiết chuyến đi',
    child: BlocBuilder<DiscoveryBloc, DiscoveryState>(
      bloc: bloc,
      builder: (context, state) {
        final loading = state.status == DiscoveryStatus.loading;
        final error = state.message;
        final data = state.data == null ? null : ApiPayload.object(state.data);
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            LadoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.wb_sunny_outlined, size: 48),
                  const SizedBox(height: 24),
                  Text(
                    'Xem trời trước khi đi',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Xem thời tiết và dự báo tại vị trí của bạn để sắp xếp các hoạt động ngoài trời.',
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: loading ? null : load,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      loading ? 'Đang tải thời tiết…' : 'Xem thời tiết',
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (data != null) ...[
              const LadoSection(title: 'Thời tiết hiện tại'),
              ..._render(data),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => Geolocator.openAppSettings(),
                child: const Text('Mở cài đặt vị trí'),
              ),
            ],
          ],
        );
      },
    ),
  );
  List<Widget> _render(Map<String, dynamic> input) {
    final current = input['current'] is Map
        ? Map<String, dynamic>.from(input['current'])
        : input;
    final labels = {
      'temperature': 'Nhiệt độ',
      'temp': 'Nhiệt độ',
      'temp_c': 'Nhiệt độ (°C)',
      'feels_like': 'Nhiệt độ cảm nhận',
      'humidity': 'Độ ẩm (%)',
      'wind_speed': 'Tốc độ gió',
      'description': 'Tình trạng',
      'condition': 'Tình trạng',
      'location': 'Khu vực',
      'name': 'Khu vực',
      'updated_at': 'Cập nhật',
    };
    final widgets = <Widget>[];
    for (final entry in labels.entries) {
      final v = current[entry.key];
      if (v is String || v is num) {
        widgets.add(
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(entry.value),
            trailing: Text('$v'),
          ),
        );
      }
    }
    final forecast = input['forecast'];
    final days = ApiPayload.items(
      forecast is Map ? forecast['forecastday'] ?? forecast : forecast,
    );
    for (final day in days) {
      widgets.add(
        LadoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${day['date'] ?? ''}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ..._renderForecast(day),
            ],
          ),
        ),
      );
    }
    if (widgets.isEmpty) {
      widgets.add(
        const LadoEmpty(title: 'Chưa có thông tin thời tiết cho vị trí này'),
      );
    }
    return widgets;
  }

  List<Widget> _renderForecast(Map<String, dynamic> day) {
    final values = day['day'] is Map
        ? Map<String, dynamic>.from(day['day'])
        : day;
    return [
      for (final key in [
        'mintemp_c',
        'maxtemp_c',
        'avgtemp_c',
        'daily_chance_of_rain',
      ])
        if (values[key] != null)
          Text(
            '${switch (key) {
              'mintemp_c' => 'Thấp nhất (°C)',
              'maxtemp_c' => 'Cao nhất (°C)',
              'avgtemp_c' => 'Trung bình (°C)',
              _ => 'Khả năng mưa (%)',
            }}: ${values[key]}',
          ),
    ];
  }
}
