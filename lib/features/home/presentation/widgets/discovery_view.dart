import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../bloc/discovery_bloc.dart';
import '../bloc/discovery_event.dart';
import '../bloc/discovery_state.dart';

/// Owns a request bloc and exposes the same loading, failure and retry UI.
class DiscoveryView extends StatelessWidget {
  const DiscoveryView({super.key, required this.event, required this.builder});
  final DiscoveryEvent event;
  final Widget Function(BuildContext, dynamic) builder;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<DiscoveryBloc>()..add(event),
    child: BlocBuilder<DiscoveryBloc, DiscoveryState>(
      builder: (context, state) {
        if (state.status == DiscoveryStatus.initial ||
            state.status == DiscoveryStatus.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == DiscoveryStatus.failure) {
          return LadoEmpty(
            title: 'Chưa tải được nội dung',
            message: state.message,
            onRetry: () => context.read<DiscoveryBloc>().add(event),
          );
        }
        return RefreshIndicator(
          onRefresh: () => context.read<DiscoveryBloc>().request(event),
          child: builder(context, state.data),
        );
      },
    ),
  );
}
