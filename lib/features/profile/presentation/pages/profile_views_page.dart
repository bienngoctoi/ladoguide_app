import 'package:flutter/material.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/design/app_design.dart';
import '../bloc/profile_query_event.dart';
import '../bloc/profile_query_state.dart';
import '../../../auth/presentation/widgets/account_gate.dart';
import '../widgets/account_widgets.dart';

class ProfileViewsPage extends StatelessWidget {
  const ProfileViewsPage({super.key});
  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Lượt xem hồ sơ',
    child: AccountGate(
      child: ProfileQueryView(
        query: const ProfileQuery(ProfileQueryKind.profileViews),
        builder: (context, state, retry) {
          if (state.status == ProfileQueryStatus.loading ||
              state.status == ProfileQueryStatus.initial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == ProfileQueryStatus.failure) {
            return LadoEmpty(
              title: 'Chưa tải được lượt xem',
              message: state.message ?? 'Vui lòng thử lại.',
              onRetry: retry,
            );
          }
          final data = ApiPayload.object(state.data);
          final entries = ApiPayload.items(
            data['views'] ?? data['recent_views'] ?? data['viewers'] ?? data,
          );
          const metrics = {
            'total_views': 'Tổng lượt xem',
            'total': 'Tổng lượt xem',
            'unique_viewers': 'Người xem',
            'views_today': 'Lượt xem hôm nay',
            'today': 'Lượt xem hôm nay',
            'this_month': 'Tháng này',
          };
          return ListView(
            padding: const EdgeInsets.all(24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: metrics.entries
                    .where((entry) => data[entry.key] is num)
                    .map(
                      (entry) => SizedBox(
                        width: 220,
                        child: LadoCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${data[entry.key]}',
                                style: Theme.of(context).textTheme.displaySmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                entry.value,
                                style: const TextStyle(color: LadoColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 24),
              if (entries.isEmpty)
                const LadoEmpty(
                  title: 'Chưa có lịch sử lượt xem',
                  message:
                      'Lượt ghé thăm hồ sơ của bạn sẽ được hiển thị tại đây.',
                ),
              ...entries.map((entry) {
                final viewer = nestedAccountObject(entry, 'viewer');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LadoCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(
                        accountText(viewer, [
                          'name',
                          'username',
                        ], 'Một người khám phá'),
                      ),
                      subtitle: Text(
                        accountText(entry, ['viewed_at', 'created_at']),
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    ),
  );
}
