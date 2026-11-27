import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/bottom_sheet_service.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../domain/entities/destination.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.onBookingRequested});

  final VoidCallback? onBookingRequested;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<HomeBloc>()..add(HomeRequested()),
    child: _HomeContent(onBookingRequested: onBookingRequested),
  );
}

class _HomeContent extends StatefulWidget {
  const _HomeContent({this.onBookingRequested});

  final VoidCallback? onBookingRequested;

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  final _searchController = TextEditingController();
  bool _openingBooking = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final bloc = context.read<HomeBloc>();
    final completed = bloc.stream.firstWhere(
      (state) => state.status != HomeStatus.loading,
    );
    if (bloc.state.status != HomeStatus.loading) {
      bloc.add(HomeRequested());
    }
    await completed;
  }

  Future<void> _openBooking() async {
    if (_openingBooking || widget.onBookingRequested == null) return;
    setState(() => _openingBooking = true);
    final authBloc = context.read<AuthBloc>();
    try {
      if (authBloc.state.status != AuthStatus.authenticated) {
        await sl<BottomSheetService>().showLoginBottomSheet();
      }
      if (mounted && authBloc.state.status == AuthStatus.authenticated) {
        widget.onBookingRequested?.call();
      }
    } finally {
      if (mounted) setState(() => _openingBooking = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    title: 'Ladoguide',
    actions: [
      IconButton(
        tooltip: 'Mở Booking',
        onPressed: _openingBooking || widget.onBookingRequested == null
            ? null
            : _openBooking,
        icon: const Icon(Icons.book_online_outlined),
      ),
    ],
    body: BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) => RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          key: const PageStorageKey('home-list'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Khám phá Lâm Đồng',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            if (state.status == HomeStatus.loading &&
                state.destinations.isEmpty)
              const Padding(padding: EdgeInsets.all(32), child: AppLoading())
            else if (state.destinations.isEmpty)
              _emptyContent(state)
            else
              ..._destinationContent(state),
            const SizedBox(height: 20),
            if (widget.onBookingRequested != null)
              SecondaryButton(
                label: 'Mở Booking',
                onPressed: _openingBooking ? null : _openBooking,
              ),
          ],
        ),
      ),
    ),
  );

  Widget _emptyContent(HomeState state) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        Text(
          state.status == HomeStatus.failure
              ? state.message ?? 'Không tải được dữ liệu Home'
              : 'Chưa có dữ liệu điểm đến',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: 'Tải lại', onPressed: _refresh),
      ],
    ),
  );

  List<Widget> _destinationContent(HomeState state) {
    final query = _searchController.text.trim().toLowerCase();
    final destinations = state.destinations
        .where((destination) => destination.name.toLowerCase().contains(query))
        .toList();
    return [
      if (state.status == HomeStatus.loading) ...[
        const LinearProgressIndicator(),
        const SizedBox(height: 12),
      ],
      if (state.status == HomeStatus.failure) ...[
        Text(
          '${state.message ?? 'Không tải được dữ liệu Home'}. Đang hiển thị dữ liệu đã tải.',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: _refresh, child: const Text('Tải lại')),
        ),
      ],
      SearchField(
        controller: _searchController,
        hint: 'Tìm trong địa điểm nổi bật',
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      Text(
        'Địa điểm nổi bật',
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      if (destinations.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text('Không có địa điểm phù hợp trong danh sách này.'),
        ),
      ...destinations.map((destination) => _DestinationCard(destination)),
    ];
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard(this.destination);

  final Destination destination;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: AppImage(
            url: destination.imageUrl,
            semanticLabel: destination.name,
          ),
        ),
        const SizedBox(height: 12),
        Text(destination.name, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            RatingWidget(rating: destination.rating),
            PriceWidget(
              price: destination.price,
              currency: destination.currency,
            ),
          ],
        ),
      ],
    ),
  );
}
