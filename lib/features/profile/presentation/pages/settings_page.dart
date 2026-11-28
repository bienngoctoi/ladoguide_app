import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../home/presentation/pages/service_status_page.dart';
import '../../domain/repositories/account_preferences_repository.dart';
import '../bloc/profile_action_bloc.dart';
import '../bloc/profile_action_event.dart';
import '../bloc/profile_action_state.dart';
import '../widgets/account_widgets.dart';
import 'public_profile_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _savingConsent = false;
  late final ProfileActionBloc _actions = sl<ProfileActionBloc>();
  bool get _subscribing => _actions.state.busy;
  String? get _newsletterError => _actions.state.message;
  bool get _subscribed => _actions.state.status == ProfileActionStatus.success;
  @override
  void dispose() {
    _actions.close();
    _email.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _subscribe() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    try {
      await _actions.execute(
        ProfileActionRequested(
          ProfileAction.subscribeNewsletter,
          data: {'email': _email.text.trim()},
        ),
      );
    } catch (_) {
      // The action BLoC exposes the server error to the form.
    }
  }

  Future<void> _openWebsite() async {
    try {
      if (!await launchUrl(
            Uri.parse('https://ladoguide.com'),
            mode: LaunchMode.externalApplication,
          ) &&
          mounted) {
        accountNotice(
          context,
          'Không mở được website. Bạn có thể truy cập ladoguide.com bằng trình duyệt.',
        );
      }
    } catch (_) {
      if (mounted) {
        accountNotice(
          context,
          'Không mở được trình duyệt. Vui lòng truy cập ladoguide.com.',
        );
      }
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProfileActionBloc, ProfileActionState>(
    bloc: _actions,
    builder: (context, state) => LadoPage(
      title: 'Tùy chọn & kết nối',
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const LadoSection(title: 'Quyền riêng tư'),
          LadoCard(
            child: Builder(
              builder: (context) {
                final preferences = sl<AccountPreferencesRepository>();
                return SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Chia sẻ dữ liệu sử dụng'),
                  subtitle: const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Cho phép Ladoguide ghi nhận những trang bạn xem và thao tác trong ứng dụng để cải thiện trải nghiệm. Mặc định tắt; bạn có thể đổi lựa chọn bất cứ lúc nào.',
                    ),
                  ),
                  value: preferences.trackingConsent,
                  onChanged: _savingConsent
                      ? null
                      : (value) async {
                          setState(() => _savingConsent = true);
                          try {
                            await preferences.setTrackingConsent(value);
                          } catch (_) {
                            if (context.mounted) {
                              accountNotice(
                                context,
                                'Không lưu được lựa chọn. Vui lòng thử lại.',
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _savingConsent = false);
                          }
                        },
                );
              },
            ),
          ),
          const LadoSection(title: 'Bản tin du lịch'),
          LadoCard(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nhận gợi ý điểm đến và câu chuyện mới từ Ladoguide. Chỉ đăng ký khi bạn muốn nhận email.',
                    style: TextStyle(height: 1.5, color: LadoColors.muted),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _email,
                    enabled: !_subscribing,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email của bạn',
                    ),
                    validator: (value) =>
                        RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Vui lòng nhập email hợp lệ',
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _subscribing ? null : _subscribe,
                    child: Text(
                      _subscribing ? 'Đang đăng ký…' : 'Đăng ký nhận tin',
                    ),
                  ),
                  if (_subscribed)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Đăng ký nhận tin thành công. Hẹn gặp bạn trong hộp thư!',
                      ),
                    ),
                  if (_newsletterError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _newsletterError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const LadoSection(title: 'Tìm người cùng khám phá'),
          LadoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _username,
                  decoration: const InputDecoration(
                    labelText: 'Tên người dùng',
                    prefixText: '@',
                  ),
                  textInputAction: TextInputAction.go,
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              PublicProfilePage(username: value.trim()),
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    if (_username.text.trim().isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PublicProfilePage(
                            username: _username.text.trim(),
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('Xem hồ sơ công khai'),
                ),
              ],
            ),
          ),
          const LadoSection(title: 'Thông tin ứng dụng'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.network_check),
            title: const Text('Kiểm tra kết nối dịch vụ'),
            trailing: const Icon(Icons.arrow_forward, size: 20),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const ServiceStatusPage(),
              ),
            ),
          ),
          LadoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Đi để có những câu chuyện của riêng mình.',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tìm hỗ trợ tài khoản và thông tin về Ladoguide trên website.',
                  style: TextStyle(color: LadoColors.muted),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _openWebsite,
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Ghé ladoguide.com'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
        ],
      ),
    ),
  );
}
