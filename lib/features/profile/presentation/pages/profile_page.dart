import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../auth/presentation/widgets/account_gate.dart';
import '../../../booking/presentation/pages/booking_page.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../widgets/account_widgets.dart';
import 'account_collection_page.dart';
import 'claim_place_page.dart';
import 'notifications_page.dart';
import 'place_submission_page.dart';
import 'profile_edit_page.dart';
import 'profile_views_page.dart';
import 'public_profile_page.dart';
import 'settings_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Tài khoản',
    actions: [
      BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) => state.status == AuthStatus.authenticated
            ? IconButton(
                tooltip: 'Đăng xuất',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  if (await confirmAccountAction(
                        context,
                        'Đăng xuất?',
                        'Bạn có thể đăng nhập lại bất cứ lúc nào.',
                      ) &&
                      context.mounted) {
                    context.read<AuthBloc>().add(AuthLogoutRequested());
                  }
                },
              )
            : const SizedBox.shrink(),
      ),
      IconButton(
        tooltip: 'Tùy chọn',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
        ),
        icon: const Icon(Icons.tune_outlined),
      ),
    ],
    child: BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state.status != AuthStatus.authenticated) {
          return const AccountGate(child: SizedBox.shrink());
        }
        return _ProfileBody(
          key: ValueKey(context.read<AuthBloc>().sessionGeneration),
        );
      },
    ),
  );
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<ProfileBloc>()..add(const ProfileRequested()),
    child: const _ProfileContent(),
  );
}

class _ProfileContent extends StatefulWidget {
  const _ProfileContent();
  @override
  State<_ProfileContent> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<_ProfileContent> {
  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  @override
  Widget build(BuildContext context) => BlocBuilder<ProfileBloc, ProfileState>(
    builder: (context, state) {
      if (state.status == ProfileStatus.initial ||
          state.status == ProfileStatus.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state.status == ProfileStatus.failure) {
        return LadoEmpty(
          title: 'Chưa tải được dữ liệu',
          message: state.message ?? 'Không tải được hồ sơ.',
          onRetry: () =>
              context.read<ProfileBloc>().add(const ProfileRequested()),
        );
      }
      final profile = state.profile;
      final name = accountText(profile, ['name'], 'Người khám phá');
      final username = accountText(profile, ['username']);
      return ListView(
        padding: const EdgeInsets.all(24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          LadoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: ClipOval(
                        child: LadoImage(
                          url: accountText(profile, ['avatar_url', 'avatar']),
                          height: 72,
                          label: 'Ảnh đại diện',
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          if (username.isNotEmpty)
                            Text(
                              '@$username',
                              style: const TextStyle(color: LadoColors.muted),
                            ),
                          if (profile['headline'] != null)
                            Text(
                              '${profile['headline']}',
                              style: const TextStyle(color: LadoColors.muted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final changed = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProfileEditPage(profile: profile),
                          ),
                        );
                        if (changed == true && context.mounted) {
                          context.read<ProfileBloc>().add(
                            const ProfileRequested(),
                          );
                        }
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Sửa hồ sơ'),
                    ),
                    if (username.isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            _open(PublicProfilePage(username: username)),
                        child: const Text('Xem hồ sơ công khai'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const LadoSection(title: 'Đã lưu & hoạt động'),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 700 ? 3 : 2;
              const entries = [
                ('favorites', 'Địa điểm đã lưu', Icons.bookmark_border_rounded),
                ('reviews', 'Đánh giá của tôi', Icons.star_outline_rounded),
                ('vouchers', 'Ưu đãi của tôi', Icons.local_offer_outlined),
                ('locations', 'Địa điểm của tôi', Icons.place_outlined),
                ('photos', 'Ảnh của tôi', Icons.photo_library_outlined),
              ];
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: entries
                    .map(
                      (entry) => SizedBox(
                        width:
                            (constraints.maxWidth - (columns - 1) * 12) /
                            columns,
                        child: LadoCard(
                          onTap: () => _open(
                            AccountCollectionPage(
                              collection: entry.$1,
                              title: entry.$2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(entry.$3, size: 28),
                              const SizedBox(height: 18),
                              Text(
                                entry.$2,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const LadoSection(title: 'Cộng đồng & quản lý'),
          _menu(
            Icons.add_location_alt_outlined,
            'Chia sẻ địa điểm mới',
            'Một góc nhỏ bạn muốn mọi người biết đến.',
            () => _open(const PlaceSubmissionPage()),
          ),
          _menu(
            Icons.storefront_outlined,
            'Xác nhận quản lý địa điểm',
            'Kết nối cơ sở kinh doanh của bạn với Ladoguide.',
            () => _open(const ClaimPlacePage()),
          ),
          _menu(
            Icons.notifications_none_rounded,
            'Thông báo',
            'Những cập nhật dành cho bạn.',
            () => _open(const NotificationsPage()),
          ),
          _menu(
            Icons.insights_outlined,
            'Lượt xem hồ sơ',
            'Ai đã ghé qua câu chuyện của bạn.',
            () => _open(const ProfileViewsPage()),
          ),
          _menu(
            Icons.tune_outlined,
            'Tùy chọn & quyền riêng tư',
            'Bạn quyết định điều mình muốn chia sẻ.',
            () => _open(const SettingsPage()),
          ),
          _menu(
            Icons.confirmation_number_outlined,
            'Đặt dịch vụ',
            'Thông tin hỗ trợ đặt dịch vụ cho chuyến đi.',
            () => _open(const BookingPage()),
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                if (await confirmAccountAction(
                      context,
                      'Đăng xuất?',
                      'Bạn có thể đăng nhập lại bất cứ lúc nào.',
                    ) &&
                    context.mounted) {
                  context.read<AuthBloc>().add(AuthLogoutRequested());
                }
              },
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Đăng xuất'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      );
    },
  );
  Widget _menu(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: LadoCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      onTap: onTap,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(title),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: const TextStyle(color: LadoColors.muted),
          ),
        ),
        trailing: const Icon(Icons.arrow_forward, size: 20),
      ),
    ),
  );
}
