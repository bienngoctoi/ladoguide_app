import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class LoginBottomSheet extends StatefulWidget {
  const LoginBottomSheet({super.key});

  @override
  State<LoginBottomSheet> createState() => _LoginBottomSheetState();
}

class _LoginBottomSheetState extends State<LoginBottomSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _register = false;
  bool _obscure = true;
  bool _googleBusy = false;
  String? _providerError;
  static Future<void>? _googleInitialization;
  static const _googleEnabled = bool.fromEnvironment('GOOGLE_SIGN_IN_ENABLED');
  static const _clientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static const _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  @override
  void dispose() {
    for (final controller in [
      _name,
      _username,
      _email,
      _password,
      _confirmation,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _google() async {
    setState(() {
      _googleBusy = true;
      _providerError = null;
    });
    try {
      final signIn = GoogleSignIn.instance;
      _googleInitialization ??= signIn.initialize(
        clientId: _clientId.isEmpty ? null : _clientId,
        serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
      );
      await _googleInitialization;
      if (!signIn.supportsAuthenticate()) {
        throw UnsupportedError(
          'Đăng nhập Google chưa khả dụng trên thiết bị này.',
        );
      }
      const scopes = ['email', 'profile'];
      final account = await signIn.authenticate(scopeHint: scopes);
      final authorization =
          await account.authorizationClient.authorizationForScopes(scopes) ??
          await account.authorizationClient.authorizeScopes(scopes);
      if (mounted) {
        context.read<AuthBloc>().add(
          AuthGoogleLoginRequested(authorization.accessToken, account.email),
        );
      }
    } on GoogleSignInException catch (error) {
      if (mounted && error.code != GoogleSignInExceptionCode.canceled) {
        setState(
          () => _providerError =
              'Không thể đăng nhập Google. Vui lòng thử lại hoặc dùng email.',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _providerError = ErrorMessage.from(error));
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _providerError = null);
    final bloc = context.read<AuthBloc>();
    if (_register) {
      bloc.add(
        AuthRegisterRequested(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
          passwordConfirmation: _confirmation.text,
          username: _username.text.trim().isEmpty
              ? null
              : _username.text.trim(),
        ),
      );
    } else {
      bloc.add(AuthLoginRequested(_email.text.trim(), _password.text));
    }
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? 'Vui lòng điền thông tin này'
      : null;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final busy = state.status == AuthStatus.loading || _googleBusy;
        final message =
            _providerError ??
            (state.status == AuthStatus.failure ? state.message : null);
        return PopScope(
          canPop: !busy,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .94,
            ),
            decoration: const BoxDecoration(
              color: LadoColors.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                12,
                24,
                28 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Form(
                    key: _form,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: LadoColors.muted.withValues(alpha: .3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              const Icon(
                                Icons.explore_outlined,
                                size: 28,
                                color: LadoColors.ink,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'ladoguide',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1,
                                      ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Đóng',
                                onPressed: busy
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Text(
                            _register ? 'Tạo tài khoản' : 'Đăng nhập tài khoản',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.2,
                                ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _register
                                ? 'Tạo tài khoản để lưu những nơi bạn yêu và cùng chia sẻ trải nghiệm.'
                                : 'Những địa điểm đã lưu và hành trình của bạn đang chờ.',
                            style: const TextStyle(
                              color: LadoColors.muted,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 28),
                          if (_register) ...[
                            TextFormField(
                              controller: _name,
                              enabled: !busy,
                              autofillHints: const [AutofillHints.name],
                              maxLength: 255,
                              decoration: const InputDecoration(
                                labelText: 'Họ và tên',
                                counterText: '',
                              ),
                              validator: _required,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _username,
                              enabled: !busy,
                              maxLength: 50,
                              decoration: const InputDecoration(
                                labelText: 'Tên người dùng (tùy chọn)',
                                counterText: '',
                              ),
                              validator: (value) =>
                                  value != null &&
                                      value.isNotEmpty &&
                                      !RegExp(
                                        r'^[a-zA-Z0-9_-]+$',
                                      ).hasMatch(value)
                                  ? 'Chỉ dùng chữ, số, dấu gạch ngang hoặc gạch dưới'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextFormField(
                            controller: _email,
                            enabled: !busy,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                            validator: (value) =>
                                RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                ).hasMatch(value?.trim() ?? '')
                                ? null
                                : 'Vui lòng nhập email hợp lệ',
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            enabled: !busy,
                            obscureText: _obscure,
                            autofillHints: [
                              _register
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            decoration: InputDecoration(
                              labelText: 'Mật khẩu',
                              suffixIcon: IconButton(
                                tooltip: _obscure
                                    ? 'Hiện mật khẩu'
                                    : 'Ẩn mật khẩu',
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Vui lòng nhập mật khẩu';
                              }
                              if (_register && value.length < 8) {
                                return 'Dùng ít nhất 8 ký tự';
                              }
                              return null;
                            },
                          ),
                          if (_register) ...[
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _confirmation,
                              enabled: !busy,
                              obscureText: _obscure,
                              autofillHints: const [AutofillHints.newPassword],
                              decoration: const InputDecoration(
                                labelText: 'Nhập lại mật khẩu',
                              ),
                              validator: (value) => value == _password.text
                                  ? null
                                  : 'Mật khẩu chưa trùng khớp',
                            ),
                          ] else ...[
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: busy
                                    ? null
                                    : () => showDialog<void>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Lấy lại mật khẩu'),
                                          content: const Text(
                                            'Ứng dụng chưa hỗ trợ đặt lại mật khẩu. Bạn có thể truy cập ladoguide.com để tìm hỗ trợ tài khoản.',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('Đã hiểu'),
                                            ),
                                          ],
                                        ),
                                      ),
                                child: const Text('Quên mật khẩu?'),
                              ),
                            ),
                          ],
                          if (message != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                message,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                          FilledButton(
                            onPressed: busy ? null : _submit,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: busy
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _register ? 'Tạo tài khoản' : 'Đăng nhập',
                                    ),
                            ),
                          ),
                          if (_googleEnabled) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: busy ? null : _google,
                              icon: const Icon(Icons.account_circle_outlined),
                              label: const Text('Tiếp tục với Google'),
                            ),
                          ],
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    _register = !_register;
                                    _providerError = null;
                                    _form.currentState?.reset();
                                  }),
                            child: Text(
                              _register
                                  ? 'Đã có tài khoản? Đăng nhập'
                                  : 'Chưa có tài khoản? Đăng ký',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
