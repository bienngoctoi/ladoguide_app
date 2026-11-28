import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../bloc/discovery_bloc.dart';
import '../bloc/discovery_event.dart';
import '../bloc/discovery_state.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';

class ServiceStatusPage extends StatelessWidget {
  const ServiceStatusPage({super.key});
  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Tình trạng dịch vụ',
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Kiểm tra kết nối của ứng dụng với Ladoguide. Nếu nội dung chưa tải được, hãy thử lại sau khi đổi kết nối mạng.',
        ),
        const SizedBox(height: 24),
        for (final entry in const {
          ServiceProbe.connection: 'Kết nối Ladoguide',
          ServiceProbe.health: 'Tình trạng máy chủ',
          ServiceProbe.configuration: 'Cấu hình ứng dụng',
        }.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _StatusTile(probe: entry.key, title: entry.value),
          ),
      ],
    ),
  );
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.probe, required this.title});
  final ServiceProbe probe;
  final String title;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<DiscoveryBloc>()..add(ServiceStatusRequested(probe)),
    child: BlocBuilder<DiscoveryBloc, DiscoveryState>(
      builder: (context, state) => LadoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (state.status == DiscoveryStatus.initial ||
                state.status == DiscoveryStatus.loading)
              const LinearProgressIndicator()
            else if (state.status == DiscoveryStatus.failure)
              Text(state.message ?? '')
            else
              const Row(
                children: [
                  Icon(Icons.check_circle_outline),
                  SizedBox(width: 8),
                  Expanded(child: Text('Đã nhận phản hồi từ máy chủ')),
                ],
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.read<DiscoveryBloc>().add(
                ServiceStatusRequested(probe),
              ),
              child: const Text('Kiểm tra lại'),
            ),
          ],
        ),
      ),
    ),
  );
}
