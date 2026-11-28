import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import '../../../../core/base/api_payload.dart';
import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../../auth/presentation/widgets/account_gate.dart';
import '../../../catalog/presentation/pages/place_detail_page.dart';
import '../bloc/profile_query_event.dart';
import '../bloc/profile_query_state.dart';
import '../widgets/account_widgets.dart';
import '../bloc/profile_action_bloc.dart';
import '../bloc/profile_action_event.dart';
import '../bloc/profile_action_state.dart';

class AccountCollectionPage extends StatelessWidget {
  const AccountCollectionPage({
    super.key,
    required this.collection,
    required this.title,
  });
  final String collection;
  final String title;

  @override
  Widget build(BuildContext context) => LadoPage(
    title: title,
    child: AccountGate(
      child: AccountPagedList(
        collection: collection,
        emptyTitle: 'Chưa có ${title.toLowerCase()}',
        itemBuilder: (context, item, refresh) {
          if (collection == 'reviews') {
            return _ReviewCard(item: item, refresh: refresh);
          }
          if (collection == 'vouchers') {
            final voucher = nestedAccountObject(item, 'voucher');
            final id = voucher['id'];
            return LadoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    accountText(voucher, ['title', 'name'], 'Ưu đãi đã lưu'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    accountText(voucher, [
                      'description',
                      'code',
                    ], 'Xem ưu đãi khi lên kế hoạch cho chuyến đi.'),
                    style: const TextStyle(color: LadoColors.muted),
                  ),
                  if (voucher['code'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: SelectableText(
                        '${voucher['code']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (id != null)
                    AccountMutationButton(
                      label: 'Bỏ lưu ưu đãi',
                      icon: Icons.bookmark_remove_outlined,
                      action: ProfileActionRequested(
                        ProfileAction.toggleVoucher,
                        id: id,
                      ),
                      onSuccess: refresh,
                    ),
                ],
              ),
            );
          }
          if (collection == 'photos') {
            final url = accountText(item, [
              'url',
              'image_url',
              'photo_url',
              'path',
            ]);
            return LadoCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LadoImage(url: url, height: 230),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      accountText(item, [
                        'caption',
                        'title',
                        'created_at',
                      ], 'Ảnh hành trình'),
                    ),
                  ),
                ],
              ),
            );
          }
          final place = nestedAccountObject(item, 'place');
          final id = place['id'] ?? item['place_id'];
          return LadoCard(
            padding: EdgeInsets.zero,
            onTap: id == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PlaceDetailPage(id: '$id'),
                    ),
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LadoImage(
                  url: accountText(place, [
                    'thumbnail',
                    'thumbnail_url',
                    'image',
                    'image_url',
                  ]),
                  height: 170,
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        accountText(place, [
                          'title',
                          'name',
                        ], 'Địa điểm của bạn'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        accountText(place, [
                          'address',
                          'description',
                        ], 'Mở địa điểm để xem chi tiết'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: LadoColors.muted),
                      ),
                      if (collection == 'favorites' && id != null) ...[
                        const SizedBox(height: 12),
                        AccountMutationButton(
                          label: 'Bỏ lưu',
                          icon: Icons.bookmark_remove_outlined,
                          action: ProfileActionRequested(
                            ProfileAction.removeFavorite,
                            id: id,
                          ),
                          onSuccess: refresh,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class AccountMutationButton extends StatefulWidget {
  const AccountMutationButton({
    super.key,
    required this.label,
    required this.action,
    required this.onSuccess,
    this.icon,
    this.confirmation,
    this.filled = false,
  });
  final String label;
  final ProfileActionRequested action;
  final VoidCallback onSuccess;
  final IconData? icon;
  final String? confirmation;
  final bool filled;
  @override
  State<AccountMutationButton> createState() => _AccountMutationButtonState();
}

class _AccountMutationButtonState extends State<AccountMutationButton> {
  late final ProfileActionBloc _actions = sl<ProfileActionBloc>();
  bool get _busy => _actions.state.busy;
  @override
  void dispose() {
    _actions.close();
    super.dispose();
  }

  Future<void> _run() async {
    if (_busy) return;
    if (widget.confirmation != null &&
        !await confirmAccountAction(
          context,
          widget.label,
          widget.confirmation!,
        )) {
      return;
    }
    if (!mounted) return;
    try {
      await _actions.execute(widget.action);
      if (mounted) widget.onSuccess();
    } catch (error) {
      if (mounted) accountNotice(context, ErrorMessage.from(error));
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProfileActionBloc, ProfileActionState>(
        bloc: _actions,
        builder: (context, state) => _buildButton(context),
      );
  Widget _buildButton(BuildContext context) {
    final icon = _busy
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(widget.icon ?? Icons.check, size: 18);
    if (widget.filled) {
      return FilledButton.icon(
        onPressed: _busy ? null : _run,
        icon: icon,
        label: Text(widget.label),
      );
    }
    return TextButton.icon(
      onPressed: _busy ? null : _run,
      icon: icon,
      label: Text(widget.label),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.item, required this.refresh});
  final Map<String, dynamic> item;
  final VoidCallback refresh;
  @override
  Widget build(BuildContext context) {
    final place = nestedAccountObject(item, 'place');
    final id = item['id'];
    return LadoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            accountText(place, ['title', 'name'], 'Đánh giá của bạn'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.star_rounded, color: LadoColors.ink, size: 20),
              const SizedBox(width: 4),
              Text('${item['rating'] ?? '—'} / 5'),
              const Spacer(),
              Text(
                accountText(item, ['created_at']).split('T').first,
                style: const TextStyle(color: LadoColors.muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            accountText(item, ['content', 'comment']),
            style: const TextStyle(height: 1.5),
          ),
          if (id != null)
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditAccountReviewPage(review: item),
                      ),
                    );
                    if (changed == true) refresh();
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Sửa đánh giá'),
                ),
                AccountMutationButton(
                  label: 'Xóa',
                  icon: Icons.delete_outline,
                  confirmation: 'Đánh giá này sẽ được xóa khỏi địa điểm.',
                  action: ProfileActionRequested(
                    ProfileAction.deleteReview,
                    id: id,
                  ),
                  onSuccess: refresh,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class EditAccountReviewPage extends StatefulWidget {
  const EditAccountReviewPage({super.key, required this.review});
  final Map<String, dynamic> review;
  @override
  State<EditAccountReviewPage> createState() => _EditAccountReviewPageState();
}

class _EditAccountReviewPageState extends State<EditAccountReviewPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _content;
  late int _rating;
  final Set<int> _tags = {};
  late final ProfileActionBloc _actions = sl<ProfileActionBloc>();
  bool get _busy => _actions.state.busy;
  String? get _error => _actions.state.message;
  @override
  void initState() {
    super.initState();
    _content = TextEditingController(
      text: accountText(widget.review, ['content', 'comment']),
    );
    _rating = int.tryParse('${widget.review['rating']}')?.clamp(1, 5) ?? 5;
    final tags = widget.review['experience_tags'];
    if (tags is List) {
      for (final tag in tags) {
        final value = int.tryParse('${tag is Map ? tag['id'] : tag}');
        if (value != null) _tags.add(value);
      }
    }
  }

  @override
  void dispose() {
    _content.dispose();
    _actions.close();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final generation = accountSessionGeneration(context);
    try {
      await _actions.execute(
        ProfileActionRequested(
          ProfileAction.updateReview,
          id: widget.review['id'],
          data: {
            'rating': _rating,
            'content': _content.text.trim(),
            'experience_tags': _tags.toList(),
          },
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
      title: 'Sửa đánh giá',
      subtitle: 'Chia sẻ trải nghiệm giúp những người đi sau.',
      child: AccountGate(
        bindToSession: true,
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: List.generate(
                  5,
                  (index) => IconButton(
                    tooltip: '${index + 1} sao',
                    onPressed: _busy
                        ? null
                        : () => setState(() => _rating = index + 1),
                    icon: Icon(
                      index < _rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: LadoColors.ink,
                      size: 34,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _content,
                enabled: !_busy,
                maxLines: 7,
                maxLength: 5000,
                decoration: const InputDecoration(
                  labelText: 'Trải nghiệm của bạn',
                ),
                validator: (value) => (value?.trim().length ?? 0) < 10
                    ? 'Viết ít nhất 10 ký tự'
                    : null,
              ),
              const SizedBox(height: 20),
              ProfileQueryView(
                query: const ProfileQuery(
                  ProfileQueryKind.taxonomy,
                  value: 'vibes',
                ),
                builder: (context, queryState, retry) {
                  if (queryState.status == ProfileQueryStatus.failure) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Chưa tải được cảm nhận. Các lựa chọn trước đó vẫn được giữ.',
                        ),
                        TextButton(
                          onPressed: retry,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    );
                  }
                  if (queryState.status != ProfileQueryStatus.success) {
                    return const LinearProgressIndicator();
                  }
                  return Wrap(
                    spacing: 8,
                    children: ApiPayload.items(queryState.data).map((vibe) {
                      final id = int.tryParse('${vibe['id']}');
                      return FilterChip(
                        label: Text(accountText(vibe, ['name', 'title'])),
                        selected: _tags.contains(id),
                        onSelected: _busy || id == null
                            ? null
                            : (selected) => setState(() {
                                selected ? _tags.add(id) : _tags.remove(id);
                              }),
                      );
                    }).toList(),
                  );
                },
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
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Đang lưu…' : 'Lưu đánh giá'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
