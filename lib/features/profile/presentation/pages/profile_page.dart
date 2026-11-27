import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/bottom_sheet_service.dart';
import '../../../../core/widgets/app_components.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final authenticated = state.status == AuthStatus.authenticated;
          final loading = state.status == AuthStatus.loading;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Hồ sơ', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              AppCard(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(
                    authenticated ? 'Tài khoản đã đăng nhập' : 'Khách du lịch',
                  ),
                  subtitle: Text(
                    authenticated
                        ? 'Bạn đang sử dụng Ladoguide bằng tài khoản của mình.'
                        : 'Đăng nhập để tiếp tục với tài khoản của bạn.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (authenticated)
                AppOutlineButton(
                  label: 'Đăng xuất',
                  onPressed: () =>
                      context.read<AuthBloc>().add(AuthLogoutRequested()),
                )
              else
                LoadingButton(
                  loading: loading,
                  label: 'Đăng nhập',
                  onPressed: () =>
                      sl<BottomSheetService>().showLoginBottomSheet(),
                ),
              if (state.message != null) ...[
                const SizedBox(height: 12),
                Text(state.message!),
              ],
            ],
          );
        },
      ),
    );
  }
}
