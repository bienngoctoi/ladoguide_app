import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/widgets/account_gate.dart';
import '../bloc/profile_query_event.dart';
import '../bloc/profile_query_state.dart';
import '../widgets/account_widgets.dart';
import '../bloc/profile_action_bloc.dart';
import '../bloc/profile_action_event.dart';
import '../bloc/profile_action_state.dart';

class ClaimPlacePage extends StatefulWidget {
  const ClaimPlacePage({super.key, this.placeId, this.placeTitle});
  final String? placeId;
  final String? placeTitle;
  @override
  State<ClaimPlacePage> createState() => _ClaimPlacePageState();
}

class _ClaimPlacePageState extends State<ClaimPlacePage> {
  final _form = GlobalKey<FormState>();
  final _search = TextEditingController();
  final _fields = {
    for (final key in [
      'claimed_business_name',
      'contact_email',
      'contact_phone',
      'note',
    ])
      key: TextEditingController(),
  };
  String? _placeId;
  String? _placeTitle;
  ProfileQuery? _results;
  late final ProfileActionBloc _actions = sl<ProfileActionBloc>();
  bool get _busy => _actions.state.busy;
  String? get _error => _actions.state.message;
  @override
  void initState() {
    super.initState();
    _placeId = widget.placeId;
    _placeTitle = widget.placeTitle;
  }

  @override
  void dispose() {
    _search.dispose();
    for (final controller in _fields.values) {
      controller.dispose();
    }
    _actions.close();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final generation = accountSessionGeneration(context);
    if (_placeId == null) {
      accountNotice(context, 'Chọn địa điểm bạn muốn xác nhận quản lý.');
      return;
    }
    try {
      if (!mounted || !accountSessionMatches(context, generation)) return;
      await _actions.execute(
        ProfileActionRequested(
          ProfileAction.claimPlace,
          data: {
            'place_id': int.parse(_placeId!),
            for (final entry in _fields.entries)
              if (entry.value.text.trim().isNotEmpty)
                entry.key: entry.value.text.trim(),
          },
        ),
      );
      if (!mounted || !accountSessionMatches(context, generation)) return;
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Đã gửi yêu cầu xác nhận'),
          content: const Text(
            'Đội ngũ Ladoguide sẽ xem xét thông tin bạn cung cấp. Hãy đảm bảo email và số điện thoại có thể liên hệ được.',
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

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProfileActionBloc, ProfileActionState>(
    bloc: _actions,
    builder: (context, state) => LadoPage(
      title: 'Bạn quản lý địa điểm này?',
      subtitle:
          'Gửi thông tin liên hệ để xác nhận quyền quản lý với Ladoguide.',
      child: AccountGate(
        bindToSession: true,
        child: PopScope(
          canPop: !_busy,
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (_placeId != null)
                  LadoCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.storefront_outlined),
                      title: Text(_placeTitle ?? 'Địa điểm đã chọn'),
                      trailing: widget.placeId == null
                          ? IconButton(
                              tooltip: 'Đổi địa điểm',
                              onPressed: () => setState(() => _placeId = null),
                              icon: const Icon(Icons.close),
                            )
                          : null,
                    ),
                  )
                else ...[
                  TextFormField(
                    controller: _search,
                    decoration: InputDecoration(
                      labelText: 'Tìm địa điểm của bạn',
                      suffixIcon: IconButton(
                        tooltip: 'Tìm kiếm',
                        onPressed: () {
                          if (_search.text.trim().isNotEmpty) {
                            setState(
                              () => _results = ProfileQuery(
                                ProfileQueryKind.searchPlaces,
                                value: _search.text.trim(),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.search),
                      ),
                    ),
                    onFieldSubmitted: (value) {
                      if (value.trim().isNotEmpty) {
                        setState(
                          () => _results = ProfileQuery(
                            ProfileQueryKind.searchPlaces,
                            value: value.trim(),
                          ),
                        );
                      }
                    },
                  ),
                  if (_results != null)
                    ProfileQueryView(
                      key: ValueKey(_results),
                      query: _results!,
                      builder: (context, queryState, retry) {
                        if (queryState.status == ProfileQueryStatus.initial ||
                            queryState.status == ProfileQueryStatus.loading) {
                          return const LinearProgressIndicator();
                        }
                        if (queryState.status == ProfileQueryStatus.failure) {
                          return Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  queryState.message ??
                                      'Chưa tìm được địa điểm.',
                                ),
                                TextButton(
                                  onPressed: retry,
                                  child: const Text('Thử lại'),
                                ),
                              ],
                            ),
                          );
                        }
                        final items = ApiPayload.items(queryState.data);
                        if (items.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'Chưa tìm thấy địa điểm. Hãy thử tên hoặc địa chỉ khác.',
                            ),
                          );
                        }
                        return Column(
                          children: items
                              .where((item) => item['id'] != null)
                              .map(
                                (place) => ListTile(
                                  title: Text(
                                    accountText(place, [
                                      'title',
                                      'name',
                                    ], 'Địa điểm'),
                                  ),
                                  subtitle: Text(
                                    accountText(place, ['address']),
                                  ),
                                  trailing: const Icon(
                                    Icons.add_circle_outline,
                                  ),
                                  onTap: () => setState(() {
                                    _placeId = '${place['id']}';
                                    _placeTitle = accountText(place, [
                                      'title',
                                      'name',
                                    ]);
                                  }),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                ],
                const SizedBox(height: 24),
                for (final entry in const {
                  'claimed_business_name': 'Tên cơ sở kinh doanh',
                  'contact_email': 'Email liên hệ',
                  'contact_phone': 'Số điện thoại',
                  'note': 'Thông tin giúp xác nhận quyền quản lý',
                }.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: TextFormField(
                      controller: _fields[entry.key],
                      enabled: !_busy,
                      decoration: InputDecoration(labelText: entry.value),
                      maxLines: entry.key == 'note' ? 5 : 1,
                      maxLength: entry.key == 'note'
                          ? 4000
                          : entry.key == 'contact_phone'
                          ? 30
                          : 255,
                      keyboardType: entry.key == 'contact_email'
                          ? TextInputType.emailAddress
                          : entry.key == 'contact_phone'
                          ? TextInputType.phone
                          : TextInputType.text,
                      validator: (value) =>
                          entry.key == 'contact_email' &&
                              value != null &&
                              value.isNotEmpty &&
                              !RegExp(
                                r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                              ).hasMatch(value.trim())
                          ? 'Email chưa hợp lệ'
                          : null,
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'Đang gửi…' : 'Gửi yêu cầu xác nhận'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
