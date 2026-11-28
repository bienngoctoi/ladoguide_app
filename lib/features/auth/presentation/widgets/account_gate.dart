import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design/app_design.dart';
import '../../../../core/services/bottom_sheet_service.dart';
import '../../../../di/injection.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_state.dart';

Future<bool> requireAuthentication(BuildContext context) async {
  final bloc = context.read<AuthBloc>();
  if (bloc.state.status == AuthStatus.authenticated) return true;
  await sl<BottomSheetService>().showLoginBottomSheet();
  return context.mounted && bloc.state.status == AuthStatus.authenticated;
}

class AccountGate extends StatefulWidget {
  const AccountGate({
    super.key,
    required this.child,
    this.bindToSession = false,
    this.message =
        'Đăng nhập để lưu lại những điều thuộc về chuyến đi của bạn.',
  });
  final Widget child;
  final bool bindToSession;
  final String message;

  @override
  State<AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<AccountGate> {
  int? _generation;
  @override
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthState>(
    builder: (context, state) {
      if (state.status == AuthStatus.authenticated) {
        final generation = context.read<AuthBloc>().sessionGeneration;
        _generation ??= generation;
        if (widget.bindToSession && generation != _generation) {
          return const LadoEmpty(
            title: 'Phiên tài khoản đã thay đổi',
            message:
                'Quay lại và mở lại biểu mẫu để tiếp tục với tài khoản hiện tại.',
          );
        }
        return widget.child;
      }
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: LadoCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.bookmark_border_rounded,
                    size: 40,
                    color: LadoColors.ink,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Đăng nhập để tiếp tục',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.message,
                    style: const TextStyle(
                      color: LadoColors.muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: state.status == AuthStatus.loading
                        ? null
                        : () => sl<BottomSheetService>().showLoginBottomSheet(),
                    child: const Text('Đăng nhập'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
