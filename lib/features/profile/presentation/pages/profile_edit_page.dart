import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/widgets/account_gate.dart';
import '../../domain/entities/account_upload.dart';
import '../widgets/account_widgets.dart';
import '../bloc/profile_action_bloc.dart';
import '../bloc/profile_action_event.dart';
import '../bloc/profile_action_state.dart';

class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({super.key, required this.profile});
  final Map<String, dynamic> profile;
  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late String _visibility;
  List<PickedAccountImage> _avatar = [];
  List<PickedAccountImage> _cover = [];
  late final ProfileActionBloc _actions = sl<ProfileActionBloc>();
  bool get _busy => _actions.state.busy;
  String? get _error => _actions.state.message;
  static const _labels = {
    'name': 'Họ và tên',
    'username': 'Tên người dùng',
    'headline': 'Một câu giới thiệu',
    'bio': 'Về bạn',
    'country': 'Quốc gia',
    'city': 'Thành phố',
    'public_contact_email': 'Email liên hệ công khai',
    'interests': 'Sở thích (ngăn cách bằng dấu phẩy)',
  };
  @override
  void initState() {
    super.initState();
    _fields = {
      for (final key in _labels.keys)
        key: TextEditingController(
          text: key == 'interests' && widget.profile[key] is List
              ? (widget.profile[key] as List).join(', ')
              : accountText(widget.profile, [key]),
        ),
    };
    _visibility = widget.profile['wishlist_visibility'] == 'public'
        ? 'public'
        : 'private';
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    _actions.close();
    super.dispose();
  }

  Future<void> _pick(bool avatar) async {
    try {
      final images = await pickAccountImages(
        maxBytes: (avatar ? 4 : 6) * 1024 * 1024,
      );
      if (images.isNotEmpty && mounted) {
        setState(() {
          avatar ? _avatar = images : _cover = images;
        });
      }
    } catch (error) {
      if (mounted) accountNotice(context, ErrorMessage.from(error));
    }
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final generation = accountSessionGeneration(context);
    try {
      final data = AccountUpload.fromMap({
        for (final entry in _fields.entries)
          if (entry.key != 'interests') entry.key: entry.value.text.trim(),
        'wishlist_visibility': _visibility,
      });
      for (final interest
          in _fields['interests']!.text
              .split(',')
              .map((value) => value.trim())
              .where((value) => value.isNotEmpty)) {
        data.fields.add(MapEntry('interests[]', interest));
      }
      if (_avatar.isNotEmpty) {
        data.files.add(MapEntry('avatar', await _avatar.single.multipart()));
      }
      if (_cover.isNotEmpty) {
        data.files.add(
          MapEntry('cover_image', await _cover.single.multipart()),
        );
      }
      if (!mounted || !accountSessionMatches(context, generation)) return;
      await _actions.execute(
        ProfileActionRequested(ProfileAction.updateProfile, upload: data),
      );
      if (!mounted || !accountSessionMatches(context, generation)) return;
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      // The action BLoC exposes the error; the session gate hides stale forms.
    }
  }

  String? _validate(String key, String? value) {
    final text = value?.trim() ?? '';
    if ((key == 'name' || key == 'username') && text.isEmpty) {
      return 'Vui lòng điền thông tin này';
    }
    if (key == 'username' && !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(text)) {
      return 'Chỉ dùng chữ, số, gạch ngang hoặc gạch dưới';
    }
    if (key == 'public_contact_email' &&
        text.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'Email chưa hợp lệ';
    }
    if (key == 'interests' &&
        text.split(',').where((entry) => entry.trim().isNotEmpty).length > 10) {
      return 'Chọn tối đa 10 sở thích';
    }
    return null;
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProfileActionBloc, ProfileActionState>(
    bloc: _actions,
    builder: (context, state) => LadoPage(
      title: 'Hồ sơ của bạn',
      subtitle: 'Để cộng đồng biết thêm một chút về người đang khám phá.',
      child: AccountGate(
        bindToSession: true,
        child: PopScope(
          canPop: !_busy,
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                AccountImagePicker(
                  label: 'Ảnh đại diện · tối đa 4 MB',
                  images: _avatar,
                  onPick: () => _pick(true),
                  onClear: () => setState(() => _avatar = []),
                  busy: _busy,
                ),
                const SizedBox(height: 16),
                AccountImagePicker(
                  label: 'Ảnh bìa · tối đa 6 MB',
                  images: _cover,
                  onPick: () => _pick(false),
                  onClear: () => setState(() => _cover = []),
                  busy: _busy,
                ),
                const SizedBox(height: 24),
                for (final entry in _fields.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: TextFormField(
                      controller: entry.value,
                      enabled: !_busy,
                      decoration: InputDecoration(
                        labelText: _labels[entry.key],
                        helperText: entry.key == 'public_contact_email'
                            ? 'Mọi người có thể thấy email này trên hồ sơ công khai.'
                            : null,
                      ),
                      maxLines: entry.key == 'bio' ? 5 : 1,
                      maxLength: switch (entry.key) {
                        'bio' => 2000,
                        'username' => 50,
                        'country' || 'city' => 120,
                        'interests' => 500,
                        _ => 255,
                      },
                      keyboardType: entry.key == 'public_contact_email'
                          ? TextInputType.emailAddress
                          : TextInputType.text,
                      validator: (value) => _validate(entry.key, value),
                    ),
                  ),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _visibility,
                  decoration: const InputDecoration(
                    labelText: 'Danh sách yêu thích',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'private',
                      child: Text('Chỉ mình tôi'),
                    ),
                    DropdownMenuItem(value: 'public', child: Text('Công khai')),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _visibility = value!),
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
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Đang lưu…' : 'Lưu hồ sơ'),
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
