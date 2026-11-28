import 'package:flutter/material.dart';

import '../../../../core/design/app_design.dart';
import '../../../auth/presentation/widgets/account_gate.dart';
import '../bloc/profile_action_event.dart';
import '../widgets/account_widgets.dart';
import 'account_collection_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  int _revision = 0;
  void _refresh() => setState(() => _revision++);
  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Thông báo',
    child: AccountGate(
      child: AccountPagedList(
        key: ValueKey(_revision),
        collection: 'notifications',
        emptyTitle: 'Bạn đã xem hết thông báo',
        header: Wrap(
          spacing: 8,
          children: [
            AccountMutationButton(
              label: 'Đánh dấu tất cả đã đọc',
              icon: Icons.done_all,
              action: const ProfileActionRequested(
                ProfileAction.readAllNotifications,
              ),
              onSuccess: _refresh,
            ),
            AccountMutationButton(
              label: 'Xóa tất cả',
              icon: Icons.delete_outline,
              confirmation: 'Xóa toàn bộ thông báo trong tài khoản của bạn?',
              action: const ProfileActionRequested(
                ProfileAction.deleteAllNotifications,
              ),
              onSuccess: _refresh,
            ),
          ],
        ),
        itemBuilder: (context, item, refresh) {
          final data = nestedAccountObject(item, 'data');
          final unread = item['read_at'] == null;
          final id = item['id'];
          return LadoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      unread
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none_outlined,
                      color: LadoColors.ink,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            accountText(data, [
                              'title',
                              'subject',
                            ], 'Thông báo Ladoguide'),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: unread
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            accountText(data, [
                              'message',
                              'body',
                              'content',
                            ], 'Bạn có một cập nhật mới.'),
                            style: const TextStyle(
                              height: 1.5,
                              color: LadoColors.muted,
                            ),
                          ),
                          if (item['created_at'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                '${item['created_at']}'
                                    .replaceFirst('T', ' ')
                                    .split('.')
                                    .first,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: LadoColors.muted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (unread)
                      const Padding(
                        padding: EdgeInsets.only(left: 8, top: 8),
                        child: Icon(
                          Icons.circle,
                          size: 8,
                          color: LadoColors.ink,
                        ),
                      ),
                  ],
                ),
                if (id != null)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (unread)
                        AccountMutationButton(
                          label: 'Đã đọc',
                          icon: Icons.done,
                          action: ProfileActionRequested(
                            ProfileAction.readNotification,
                            id: id,
                          ),
                          onSuccess: refresh,
                        ),
                      AccountMutationButton(
                        label: 'Xóa',
                        icon: Icons.delete_outline,
                        confirmation: 'Xóa thông báo này?',
                        action: ProfileActionRequested(
                          ProfileAction.deleteNotification,
                          id: id,
                        ),
                        onSuccess: refresh,
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
