import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../../../core/base/app_exception.dart';
import '../bloc/trip_detail_bloc.dart';
import '../bloc/trip_detail_event.dart';
import '../bloc/trip_detail_state.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../domain/entities/trip_item_input.dart';
import '../../domain/repositories/trips_repository.dart';

class TripDetailPage extends StatefulWidget {
  const TripDetailPage({
    super.key,
    required this.id,
    this.newlyCreated = false,
  });
  final String id;
  final bool newlyCreated;

  @override
  State<TripDetailPage> createState() => _TripDetailPageState();
}

class _TripDetailPageState extends State<TripDetailPage> {
  late final TripsRepository _repository = sl<TripsRepository>();
  late final TripDetailBloc _bloc;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _bloc = sl<TripDetailBloc>()
      ..add(TripDetailRequested(widget.id, newlyCreated: widget.newlyCreated));
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final completed = _bloc.stream.firstWhere(
      (state) =>
          state.status == TripDetailStatus.success ||
          state.status == TripDetailStatus.failure,
    );
    _bloc.add(
      TripDetailRequested(widget.id, newlyCreated: _bloc.state.newlyCreated),
    );
    await completed;
  }

  Future<TripDetailState> _dispatch(TripDetailEvent event) async {
    final version = _bloc.state.actionVersion + 1;
    final completed = _bloc.stream.firstWhere(
      (state) =>
          state.actionVersion == version &&
          (state.actionStatus == TripActionStatus.success ||
              state.actionStatus == TripActionStatus.failure),
    );
    _bloc.add(event);
    final state = await completed;
    if (state.actionStatus == TripActionStatus.failure) {
      throw AppException(
        state.actionMessage ?? 'Không thực hiện được yêu cầu.',
      );
    }
    return state;
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<bool> _mutate(TripDetailEvent event, String message) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      await _dispatch(event);
      if (!mounted) return true;
      if (!_bloc.sessionIsCurrent) return false;
      _message(message);
      await _reload();
      return true;
    } catch (error) {
      _message(ErrorMessage.from(error));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addDays() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final range = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 3, 12, 31),
      helpText: 'Chọn các ngày cho chuyến đi',
      saveText: 'Thêm ngày',
    );
    if (range == null || !mounted) return;
    final dates = <DateTime>[];
    var date = range.start;
    while (!date.isAfter(range.end)) {
      dates.add(date);
      date = DateTime(date.year, date.month, date.day + 1);
    }
    await _mutate(
      TripDaysAdded(widget.id, dates),
      'Đã thêm ngày vào hành trình.',
    );
  }

  Future<void> _addStop(String? date) async {
    final input = await showModalBottomSheet<_StopInput>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddStopSheet(
        repository: _repository,
        initialDate: DateTime.tryParse(date ?? ''),
      ),
    );
    if (input == null || !mounted) return;
    await _mutate(
      TripItemsAdded(widget.id, input.date, [input.item]),
      'Đã thêm điểm dừng.',
    );
  }

  Future<void> _clone() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await _dispatch(TripCloned(widget.id));
      if (!mounted) return;
      if (!_bloc.sessionIsCurrent) return;
      _message('Đã tạo bản sao hành trình.');
      final id = result.clonedId;
      if (id != null && id != widget.id) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TripDetailPage(id: id, newlyCreated: true),
          ),
        );
      } else if (id == null) {
        _message('Máy chủ chưa trả về mã của bản sao.');
      }
    } catch (error) {
      _message(ErrorMessage.from(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _delete() async {
    if (!await _confirm(
      'Xóa hành trình?',
      'Các ngày và điểm dừng trong hành trình này cũng sẽ bị xóa.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await _dispatch(TripDeleted(widget.id));
      if (mounted && _bloc.sessionIsCurrent) Navigator.of(context).pop();
    } catch (error) {
      _message(ErrorMessage.from(error));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Hành trình',
    actions: [
      IconButton(
        tooltip: 'Tải lại',
        onPressed: _busy ? null : _reload,
        icon: const Icon(Icons.refresh),
      ),
    ],
    child: BlocBuilder<TripDetailBloc, TripDetailState>(
      bloc: _bloc,
      builder: (context, state) {
        if (state.status == TripDetailStatus.initial ||
            state.status == TripDetailStatus.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == TripDetailStatus.failure) {
          return LadoEmpty(
            title: 'Chưa mở được hành trình',
            message: state.message,
            onRetry: _reload,
          );
        }
        final data = state;
        final trip = data.trip;
        final canEdit = data.canEdit;
        final days = _dayGroups(trip);
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              LadoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.route_outlined,
                      color: LadoColors.accent,
                      size: 36,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${trip['name'] ?? trip['title'] ?? 'Hành trình'}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if ((trip['description'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('${trip['description']}'),
                    ],
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          avatar: const Icon(
                            Icons.calendar_month_outlined,
                            size: 18,
                          ),
                          label: Text('${days.length} ngày'),
                        ),
                        if (trip['is_public'] != null)
                          Chip(
                            label: Text(
                              trip['is_public'] == true ||
                                      trip['is_public'] == 1
                                  ? 'Công khai'
                                  : 'Riêng tư',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _clone,
                      icon: const Icon(Icons.copy_outlined),
                      label: const Text('Lưu thành bản sao của tôi'),
                    ),
                  ],
                ),
              ),
              if (canEdit) ...[
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _addDays,
                      icon: const Icon(Icons.event_available_outlined),
                      label: const Text('Thêm ngày'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _addStop(null),
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('Thêm điểm dừng'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _mutate(
                              TripOptimized(widget.id, route: true),
                              'Đã tối ưu đường đi.',
                            ),
                      icon: const Icon(Icons.alt_route),
                      label: const Text('Tối ưu đường đi'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _mutate(
                              TripOptimized(widget.id),
                              'Đã tối ưu hành trình.',
                            ),
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('Tối ưu lịch trình'),
                    ),
                  ],
                ),
              ],
              if (_busy)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: LinearProgressIndicator(),
                ),
              const SizedBox(height: 28),
              const LadoSection(title: 'Từng ngày, từng điểm đến'),
              const SizedBox(height: 16),
              if (days.isEmpty)
                LadoEmpty(
                  title: 'Hành trình chưa có điểm dừng',
                  message: canEdit
                      ? 'Thêm ngày và địa điểm để bắt đầu lên kế hoạch.'
                      : 'Chủ hành trình chưa thêm lịch trình.',
                ),
              for (final day in days) ...[
                LadoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.today_outlined,
                            color: LadoColors.accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _displayDate(day.date),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          if (canEdit)
                            IconButton(
                              tooltip: 'Thêm điểm dừng',
                              onPressed: _busy
                                  ? null
                                  : () => _addStop(day.date),
                              icon: const Icon(Icons.add),
                            ),
                        ],
                      ),
                      if (day.items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 14),
                          child: Text('Một ngày còn để ngỏ.'),
                        ),
                      for (var i = 0; i < day.items.length; i++)
                        _stopTile(day.items[i], i + 1, canEdit),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (canEdit)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _busy ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Xóa hành trình'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );

  Widget _stopTile(Map<String, dynamic> item, int number, bool canEdit) {
    final nested = item['place'] ?? item['location'];
    final place = nested is Map ? Map<String, dynamic>.from(nested) : item;
    final times = [
      if (item['arrival_time'] != null) '${item['arrival_time']}',
      if (item['departure_time'] != null) '${item['departure_time']}',
    ].join(' – ');
    final details = [
      if (times.isNotEmpty) times,
      if (item['duration'] != null) '${item['duration']}',
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: LadoColors.canvas,
            child: Text(
              '$number',
              style: const TextStyle(color: LadoColors.ink),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${place['title'] ?? place['name'] ?? 'Điểm dừng'}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (place['address'] != null)
                  Text(
                    '${place['address']}',
                    style: const TextStyle(color: LadoColors.muted),
                  ),
                if (details.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(details.join(' · ')),
                  ),
              ],
            ),
          ),
          if (canEdit && item['id'] != null)
            IconButton(
              tooltip: 'Xóa điểm dừng',
              onPressed: _busy
                  ? null
                  : () async {
                      if (await _confirm(
                            'Xóa điểm dừng?',
                            'Địa điểm sẽ được bỏ khỏi lịch trình này.',
                          ) &&
                          mounted) {
                        await _mutate(
                          TripItemDeleted(widget.id, '${item['id']}'),
                          'Đã xóa điểm dừng.',
                        );
                      }
                    },
              icon: const Icon(Icons.close, size: 20),
            ),
        ],
      ),
    );
  }
}

class _TripDay {
  const _TripDay(this.date, this.items);
  final String date;
  final List<Map<String, dynamic>> items;
}

List<_TripDay> _dayGroups(Map<String, dynamic> trip) {
  final grouped = <String, List<Map<String, dynamic>>>{};
  final days = trip['days'];
  if (days is List) {
    for (final value in days) {
      if (value is String) {
        grouped.putIfAbsent(value.split('T').first, () => []);
      }
      if (value is Map) {
        final date = (value['date'] ?? value['day_date'] ?? '')
            .toString()
            .split('T')
            .first;
        if (date.isNotEmpty) {
          grouped[date] = ApiPayload.items(
            value['items'] ?? value['locations'] ?? [],
          );
        }
      }
    }
  } else if (days is Map) {
    for (final entry in days.entries) {
      grouped['${entry.key}'] = ApiPayload.items(entry.value);
    }
  }
  if (trip['items'] is List) {
    for (final value in (trip['items'] as List).whereType<Map>()) {
      final item = Map<String, dynamic>.from(value);
      final date = (item['date'] ?? item['day_date'] ?? 'Chưa xếp ngày')
          .toString()
          .split('T')
          .first;
      final list = grouped.putIfAbsent(date, () => []);
      if (!list.any(
        (existing) => existing['id'] != null && existing['id'] == item['id'],
      )) {
        list.add(item);
      }
    }
  }
  final dates = grouped.keys.toList()..sort();
  return dates.map((date) => _TripDay(date, grouped[date]!)).toList();
}

String _displayDate(String date) {
  final value = DateTime.tryParse(date);
  return value == null
      ? date
      : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _StopInput {
  const _StopInput(this.date, this.item);
  final DateTime date;
  final TripItemInput item;
}

class _AddStopSheet extends StatefulWidget {
  const _AddStopSheet({required this.repository, this.initialDate});
  final TripsRepository repository;
  final DateTime? initialDate;
  @override
  State<_AddStopSheet> createState() => _AddStopSheetState();
}

class _AddStopSheetState extends State<_AddStopSheet> {
  final _query = TextEditingController();
  final _duration = TextEditingController();
  List<Map<String, dynamic>> _places = [];
  Map<String, dynamic>? _selected;
  late DateTime _date;
  TimeOfDay? _arrival;
  TimeOfDay? _departure;
  bool _searching = false;
  String? _error;
  int _searchGeneration = 0;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    final initial = widget.initialDate;
    _date = initial != null && !initial.isBefore(today) ? initial : today;
  }

  @override
  void dispose() {
    _query.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.isEmpty) return;
    final generation = ++_searchGeneration;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final response = await widget.repository.searchPlaces(query);
      if (mounted && generation == _searchGeneration) {
        setState(() => _places = response);
      }
    } catch (error) {
      if (mounted && generation == _searchGeneration) {
        setState(() => _error = ErrorMessage.from(error));
      }
    } finally {
      if (mounted && generation == _searchGeneration) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final result = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 3, 12, 31),
      initialDate: _date,
    );
    if (result != null && mounted) setState(() => _date = result);
  }

  Future<void> _pickTime(bool arrival) async {
    final result = await showTimePicker(
      context: context,
      initialTime:
          (arrival ? _arrival : _departure) ??
          const TimeOfDay(hour: 9, minute: 0),
    );
    if (result != null && mounted) {
      setState(() {
        if (arrival) {
          _arrival = result;
        } else {
          _departure = result;
        }
      });
    }
  }

  String? _time(TimeOfDay? value) => value == null
      ? null
      : '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  void _submit() {
    final id = int.tryParse('${_selected?['id'] ?? ''}');
    if (id == null) {
      setState(() => _error = 'Chọn một địa điểm từ kết quả tìm kiếm.');
      return;
    }
    final item = TripItemInput(
      locationId: id,
      duration: _duration.text,
      arrivalTime: _time(_arrival),
      departureTime: _time(_departure),
    );
    try {
      item.toJson();
      Navigator.pop(context, _StopInput(_date, item));
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      24,
      24,
      24,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Thêm một điểm dừng',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _query,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(
            labelText: 'Tìm địa điểm',
            suffixIcon: IconButton(
              tooltip: 'Tìm kiếm',
              onPressed: _searching ? null : _search,
              icon: const Icon(Icons.search),
            ),
          ),
        ),
        if (_searching) const LinearProgressIndicator(),
        if (!_searching && _places.isEmpty && _query.text.isNotEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Tìm theo tên địa điểm rồi chọn kết quả.'),
          ),
        if (_places.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: RadioGroup<String>(
              groupValue: _selected?['id']?.toString(),
              onChanged: (id) => setState(
                () => _selected = _places.firstWhere(
                  (place) => '${place['id']}' == id,
                ),
              ),
              child: ListView(
                shrinkWrap: true,
                children: _places
                    .map(
                      (place) => RadioListTile<String>(
                        value: '${place['id']}',
                        title: Text(
                          '${place['title'] ?? place['name'] ?? 'Địa điểm'}',
                        ),
                        subtitle: place['address'] == null
                            ? null
                            : Text(
                                '${place['address']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _pickDate,
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            _displayDate(
              '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _duration,
          maxLength: 32,
          decoration: const InputDecoration(
            labelText: 'Thời lượng (tùy chọn)',
            hintText: 'Ví dụ: 1 giờ 30 phút',
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InputChip(
              label: Text('Giờ đến: ${_time(_arrival) ?? 'Chưa chọn'}'),
              onPressed: () => _pickTime(true),
              onDeleted: _arrival == null
                  ? null
                  : () => setState(() => _arrival = null),
            ),
            InputChip(
              label: Text('Giờ rời đi: ${_time(_departure) ?? 'Chưa chọn'}'),
              onPressed: () => _pickTime(false),
              onDeleted: _departure == null
                  ? null
                  : () => setState(() => _departure = null),
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _submit,
            child: const Text('Thêm vào hành trình'),
          ),
        ),
      ],
    ),
  );
}
