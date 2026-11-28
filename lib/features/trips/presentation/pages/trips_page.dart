import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../bloc/trips_bloc.dart';
import '../bloc/trips_event.dart';
import '../bloc/trips_state.dart';
import 'trip_detail_page.dart';

class TripsPage extends StatefulWidget {
  const TripsPage({super.key});

  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends State<TripsPage> {
  final _city = TextEditingController();
  final _days = TextEditingController();
  final _sort = TextEditingController();
  late final TripsBloc _bloc;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _bloc = sl<TripsBloc>()..add(const TripsRequested());
  }

  @override
  void dispose() {
    _city.dispose();
    _days.dispose();
    _sort.dispose();
    _bloc.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final days = int.tryParse(_days.text.trim());
    if (_days.text.trim().isNotEmpty && (days == null || days < 1)) {
      _message('Số ngày cần là một số nguyên lớn hơn 0.');
      return;
    }
    final completed = _bloc.stream.firstWhere(
      (state) =>
          state.status != TripsStatus.loading &&
          state.status != TripsStatus.initial,
    );
    _bloc.add(TripsRequested(city: _city.text, days: days, sort: _sort.text));
    await completed;
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _open(String id, {bool newlyCreated = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TripDetailPage(id: id, newlyCreated: newlyCreated),
      ),
    );
    if (mounted) await _reload();
  }

  Future<void> _create() async {
    final input = await showModalBottomSheet<_NewTrip>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _CreateTripSheet(),
    );
    if (input == null || !mounted) return;
    setState(() => _creating = true);
    try {
      final version = _bloc.state.creationVersion + 1;
      final completed = _bloc.stream.firstWhere(
        (state) =>
            state.creationVersion == version &&
            (state.creationStatus == TripCreationStatus.success ||
                state.creationStatus == TripCreationStatus.failure),
      );
      _bloc.add(
        TripCreated(
          name: input.name,
          description: input.description,
          isPublic: input.isPublic,
        ),
      );
      final state = await completed;
      if (!mounted) return;
      if (state.creationStatus == TripCreationStatus.failure) {
        _message(state.creationMessage ?? 'Không thực hiện được yêu cầu.');
        return;
      }
      final id = state.createdId;
      _message('Đã tạo hành trình.');
      if (id != null && id.isNotEmpty) {
        await _open(id, newlyCreated: true);
      } else {
        _message('Hành trình đã được tạo nhưng máy chủ chưa trả về mã để mở.');
        await _reload();
      }
    } catch (error) {
      _message(ErrorMessage.from(error));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Những ngày đáng nhớ',
    subtitle:
        'Tìm cảm hứng từ cộng đồng. Tự sắp xếp một hành trình của riêng bạn.',
    actions: [
      FilledButton.icon(
        onPressed: _creating ? null : _create,
        icon: Icon(_creating ? Icons.hourglass_top : Icons.add),
        label: const Text('Tạo hành trình'),
      ),
    ],
    child: RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          LadoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tìm hành trình công khai',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _city,
                  decoration: const InputDecoration(
                    labelText: 'Thành phố',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _days,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số ngày',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Tùy chọn sắp xếp'),
                  children: [
                    TextField(
                      controller: _sort,
                      decoration: const InputDecoration(
                        labelText: 'Mã sắp xếp (tùy chọn)',
                        helperText: 'Để trống để dùng thứ tự mặc định.',
                        helperMaxLines: 2,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _reload,
                  icon: const Icon(Icons.tune),
                  label: const Text('Áp dụng'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const LadoSection(title: 'Hành trình từ cộng đồng'),
          const SizedBox(height: 12),
          BlocBuilder<TripsBloc, TripsState>(
            bloc: _bloc,
            builder: (context, state) {
              if (state.status == TripsStatus.initial ||
                  state.status == TripsStatus.loading) {
                return const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (state.status == TripsStatus.failure) {
                return LadoEmpty(
                  title: 'Chưa tải được hành trình',
                  message: state.message,
                  onRetry: _reload,
                );
              }
              final trips = state.trips;
              if (trips.isEmpty) {
                return const LadoEmpty(
                  title: 'Chưa có hành trình phù hợp',
                  message: 'Thử thay đổi thành phố hoặc số ngày.',
                );
              }
              return Column(
                children: trips.map((trip) {
                  final id = trip['id']?.toString();
                  final city = trip['city'] ?? trip['destination'];
                  final days = trip['days_count'] ?? trip['total_days'];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: LadoCard(
                      onTap: id == null ? null : () => _open(id),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.route_outlined,
                                color: LadoColors.accent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '${trip['name'] ?? trip['title'] ?? 'Hành trình'}',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              if (id != null) const Icon(Icons.arrow_forward),
                            ],
                          ),
                          if (city != null || days != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              [
                                if (city != null) '$city',
                                if (days != null) '$days ngày',
                              ].join(' · '),
                              style: const TextStyle(color: LadoColors.muted),
                            ),
                          ],
                          if ((trip['description'] ?? '')
                              .toString()
                              .isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              '${trip['description']}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _NewTrip {
  const _NewTrip(this.name, this.description, this.isPublic);
  final String name;
  final String description;
  final bool isPublic;
}

class _CreateTripSheet extends StatefulWidget {
  const _CreateTripSheet();

  @override
  State<_CreateTripSheet> createState() => _CreateTripSheetState();
}

class _CreateTripSheetState extends State<_CreateTripSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _public = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      24,
      24,
      24,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bắt đầu một chuyến đi',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text('Đặt tên, thêm ngày rồi chọn các điểm dừng bạn muốn ghé.'),
          const SizedBox(height: 24),
          TextFormField(
            controller: _name,
            maxLength: 180,
            decoration: const InputDecoration(labelText: 'Tên hành trình'),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Nhập tên hành trình.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            maxLines: 3,
            maxLength: 4000,
            decoration: const InputDecoration(labelText: 'Mô tả (tùy chọn)'),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Chia sẻ công khai'),
            subtitle: const Text('Cho phép mọi người khám phá hành trình này.'),
            value: _public,
            onChanged: (value) => setState(() => _public = value),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                if (_form.currentState!.validate()) {
                  Navigator.pop(
                    context,
                    _NewTrip(_name.text, _description.text, _public),
                  );
                }
              },
              child: const Text('Tạo hành trình'),
            ),
          ),
        ],
      ),
    ),
  );
}
