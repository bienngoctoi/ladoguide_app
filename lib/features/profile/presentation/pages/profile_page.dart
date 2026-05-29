import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/app_components.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Hồ sơ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        const AppCard(
          child: ListTile(
            leading: CircleAvatar(child: Icon(Icons.person)),
            title: Text('Khách du lịch'),
            subtitle: Text('Đăng nhập để lưu lịch trình, đặt chỗ và bình luận'),
          ),
        ),
        const SizedBox(height: 12),
        AppOutlineButton(
          label: 'Đăng xuất',
          onPressed: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
        ),
      ],
    );
  }
}
