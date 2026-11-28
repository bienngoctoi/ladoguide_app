import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/widgets/account_gate.dart';
import '../bloc/profile_query_bloc.dart';
import '../bloc/profile_query_event.dart';
import '../bloc/profile_query_state.dart';
import '../../domain/entities/account_upload.dart';
import '../widgets/account_widgets.dart';
import '../bloc/profile_action_bloc.dart';
import '../bloc/profile_action_event.dart';
import '../bloc/profile_action_state.dart';

class PlaceSubmissionPage extends StatefulWidget {
  const PlaceSubmissionPage({super.key});
  @override
  State<PlaceSubmissionPage> createState() => _PlaceSubmissionPageState();
}

class _PlaceSubmissionPageState extends State<PlaceSubmissionPage> {
  final _form = GlobalKey<FormState>();
  final _fields = {
    for (final key in [
      'title',
      'description',
      'address',
      'phone',
      'website',
      'lat',
      'lng',
      'source_map_url',
      'opening_hours',
      'highlight_note',
    ])
      key: TextEditingController(),
  };
  final Map<String, dynamic> _taxonomy = {};
  final Map<String, dynamic> _resolved = {};
  List<PickedAccountImage> _thumbnail = [];
  List<PickedAccountImage> _gallery = [];
  late final ProfileQueryBloc _queries = sl<ProfileQueryBloc>();
  late final ProfileActionBloc _actions = sl<ProfileActionBloc>();
  bool get _busy => _actions.state.busy;
  bool _locating = false;
  String? get _error => _actions.state.message;
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    _actions.close();
    _queries.close();
    super.dispose();
  }

  Future<void> _pick(bool thumbnail) async {
    try {
      final result = await pickAccountImages(
        multiple: !thumbnail,
        maxCount: thumbnail ? 1 : 9,
      );
      if (result.isNotEmpty && mounted) {
        setState(() {
          thumbnail ? _thumbnail = result : _gallery = result;
        });
      }
    } catch (error) {
      if (mounted) accountNotice(context, ErrorMessage.from(error));
    }
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const FormatException('Hãy bật dịch vụ vị trí trên thiết bị.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          accountNotice(
            context,
            'Chưa có quyền vị trí. Bạn có thể nhập tọa độ hoặc cấp quyền trong Cài đặt thiết bị.',
          );
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      _fields['lat']!.text = '${position.latitude}';
      _fields['lng']!.text = '${position.longitude}';
      setState(() {});
    } catch (error) {
      if (mounted) accountNotice(context, ErrorMessage.from(error));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _lookup(bool mapUrl) async {
    final input = _fields[mapUrl ? 'source_map_url' : 'address']!.text.trim();
    if (input.isEmpty) {
      accountNotice(
        context,
        mapUrl ? 'Dán liên kết Google Maps trước.' : 'Nhập địa chỉ trước.',
      );
      return;
    }
    setState(() => _locating = true);
    try {
      final response = await _queries.load(
        ProfileQuery(
          mapUrl
              ? ProfileQueryKind.resolveMapUrl
              : ProfileQueryKind.geocodeAddress,
          value: input,
        ),
      );
      var result = ApiPayload.object(response);
      if (result.isEmpty && ApiPayload.items(response).isNotEmpty) {
        result = ApiPayload.items(response).first;
      }
      final lat = result['lat'] ?? result['latitude'];
      final lng = result['lng'] ?? result['longitude'] ?? result['lon'];
      if (!mounted) return;
      if (lat != null && lng != null) {
        _fields['lat']!.text = '$lat';
        _fields['lng']!.text = '$lng';
        for (final key in ['google_maps_cid', 'google_maps_feature_id']) {
          if (result[key] != null) _resolved[key] = result[key];
        }
        if (_fields['address']!.text.isEmpty) {
          _fields['address']!.text = accountText(result, [
            'address',
            'formatted_address',
            'display_name',
          ]);
        }
        accountNotice(
          context,
          'Đã tìm được tọa độ. Hãy kiểm tra trước khi gửi.',
        );
      } else {
        accountNotice(
          context,
          'Chưa tìm được tọa độ. Bạn có thể nhập trực tiếp.',
        );
      }
    } catch (error) {
      if (mounted) accountNotice(context, ErrorMessage.from(error));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  String? _coordinate(String? value, bool latitude) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final number = double.tryParse(text);
    final limit = latitude ? 90 : 180;
    if (number == null ||
        !number.isFinite ||
        number < -limit ||
        number > limit) {
      return 'Nhập giá trị từ -$limit đến $limit';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final generation = accountSessionGeneration(context);
    final latitude = _fields['lat']!.text.trim();
    final longitude = _fields['lng']!.text.trim();
    if (latitude.isEmpty != longitude.isEmpty) {
      accountNotice(context, 'Nhập đủ cả vĩ độ và kinh độ.');
      return;
    }
    try {
      final data = AccountUpload.fromMap({
        for (final entry in _fields.entries)
          if (entry.value.text.trim().isNotEmpty)
            entry.key: entry.value.text.trim(),
        ..._taxonomy,
        ..._resolved,
        if (latitude.isNotEmpty) 'coordinate_pair': '$latitude,$longitude',
      });
      if (_thumbnail.isNotEmpty) {
        data.files.add(
          MapEntry('thumbnail', await _thumbnail.single.multipart()),
        );
      }
      for (final image in _gallery) {
        data.files.add(MapEntry('gallery[]', await image.multipart()));
      }
      if (!mounted || !accountSessionMatches(context, generation)) return;
      await _actions.execute(
        ProfileActionRequested(ProfileAction.submitPlace, upload: data),
      );
      if (!mounted || !accountSessionMatches(context, generation)) return;
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cảm ơn bạn đã chia sẻ!'),
          content: const Text(
            'Địa điểm đã được gửi để xét duyệt. Bạn đang giúp bản đồ có thêm một điều thú vị.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hoàn tất'),
            ),
          ],
        ),
      );
      if (mounted && accountSessionMatches(context, generation)) {
        Navigator.pop(context, true);
      }
    } catch (_) {
      // The action BLoC exposes the error; the session gate hides stale forms.
    }
  }

  Widget _field(
    String key,
    String label, {
    int? maxLength,
    int lines = 1,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: TextFormField(
      controller: _fields[key],
      enabled: !_busy,
      maxLength: maxLength,
      maxLines: lines,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: label),
      validator: validator,
    ),
  );
  List<Map<String, dynamic>> _flatten(dynamic raw) {
    final result = <Map<String, dynamic>>[];
    void add(List<Map<String, dynamic>> items) {
      for (final item in items) {
        if (item['id'] != null &&
            !result.any((entry) => '${entry['id']}' == '${item['id']}')) {
          result.add(item);
        }
        add(ApiPayload.items(item['children']));
      }
    }

    add(ApiPayload.items(raw));
    return result;
  }

  String? _url(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
            ['http', 'https'].contains(uri.scheme) &&
            uri.host.isNotEmpty
        ? null
        : 'Nhập liên kết bắt đầu bằng https://';
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProfileActionBloc, ProfileActionState>(
    bloc: _actions,
    builder: (context, state) => LadoPage(
      title: 'Chia sẻ một địa điểm',
      subtitle:
          'Một góc hay ho bạn biết có thể là điểm đến tiếp theo của ai đó.',
      child: AccountGate(
        bindToSession: true,
        child: PopScope(
          canPop: !_busy,
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const LadoSection(title: 'Thông tin địa điểm'),
                _field(
                  'title',
                  'Tên địa điểm *',
                  maxLength: 255,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Vui lòng nhập tên địa điểm'
                      : null,
                ),
                _field('description', 'Có gì thú vị ở đây?', lines: 5),
                _field('address', 'Địa chỉ', maxLength: 255),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _busy || _locating ? null : () => _lookup(false),
                    icon: const Icon(Icons.search),
                    label: const Text('Tìm tọa độ từ địa chỉ'),
                  ),
                ),
                ProfileQueryView(
                  query: const ProfileQuery(ProfileQueryKind.taxonomies),
                  builder: (context, queryState, retry) {
                    if (queryState.status == ProfileQueryStatus.failure) {
                      return LadoCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Chưa tải được danh mục. Bạn vẫn có thể gửi địa điểm.',
                            ),
                            TextButton(
                              onPressed: retry,
                              child: const Text('Thử lại'),
                            ),
                          ],
                        ),
                      );
                    }
                    if (queryState.status != ProfileQueryStatus.success) {
                      return const LinearProgressIndicator();
                    }
                    final taxonomies = queryState.data as List<dynamic>;
                    const keys = ['area_id', 'type_id', 'vibe_id'];
                    const labels = ['Khu vực', 'Loại địa điểm', 'Cảm nhận'];
                    return Column(
                      children: List.generate(
                        3,
                        (index) => Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: DropdownButtonFormField<String>(
                            initialValue: _taxonomy[keys[index]]?.toString(),
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: labels[index],
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: '',
                                child: Text('Chưa chọn'),
                              ),
                              ..._flatten(taxonomies[index]).map(
                                (item) => DropdownMenuItem(
                                  value: '${item['id']}',
                                  child: Text(
                                    accountText(item, ['name', 'title']),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: _busy
                                ? null
                                : (value) => setState(() {
                                    if (value == null || value.isEmpty) {
                                      _taxonomy.remove(keys[index]);
                                    } else {
                                      _taxonomy[keys[index]] = int.parse(value);
                                    }
                                  }),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const LadoSection(title: 'Vị trí & liên hệ'),
                _field(
                  'source_map_url',
                  'Liên kết Google Maps',
                  maxLength: 4000,
                  keyboard: TextInputType.url,
                  validator: _url,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy || _locating
                          ? null
                          : () => _lookup(true),
                      icon: const Icon(Icons.link),
                      label: const Text('Lấy vị trí từ liên kết'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy || _locating ? null : _locate,
                      icon: const Icon(Icons.my_location),
                      label: const Text('Dùng vị trí hiện tại'),
                    ),
                  ],
                ),
                if (_locating)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(),
                  ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _field(
                        'lat',
                        'Vĩ độ',
                        keyboard: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        validator: (value) => _coordinate(value, true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        'lng',
                        'Kinh độ',
                        keyboard: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        validator: (value) => _coordinate(value, false),
                      ),
                    ),
                  ],
                ),
                _field(
                  'phone',
                  'Số điện thoại',
                  maxLength: 20,
                  keyboard: TextInputType.phone,
                ),
                _field(
                  'website',
                  'Website',
                  maxLength: 255,
                  keyboard: TextInputType.url,
                  validator: _url,
                ),
                _field(
                  'opening_hours',
                  'Giờ mở cửa',
                  maxLength: 1000,
                  lines: 2,
                ),
                _field(
                  'highlight_note',
                  'Điều nên biết trước khi đến',
                  maxLength: 2000,
                  lines: 3,
                ),
                const LadoSection(title: 'Hình ảnh địa điểm'),
                AccountImagePicker(
                  label: 'Ảnh đại diện địa điểm · tối đa 4 MB',
                  images: _thumbnail,
                  onPick: () => _pick(true),
                  onClear: () => setState(() => _thumbnail = []),
                  busy: _busy,
                ),
                const SizedBox(height: 16),
                AccountImagePicker(
                  label: 'Thư viện · tối đa 9 ảnh, mỗi ảnh 4 MB',
                  images: _gallery,
                  onPick: () => _pick(false),
                  onClear: () => setState(() => _gallery = []),
                  busy: _busy,
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(
                    _busy ? 'Đang gửi…' : 'Gửi địa điểm để xét duyệt',
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
