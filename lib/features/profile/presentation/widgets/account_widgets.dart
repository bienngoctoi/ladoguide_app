import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

import '../../domain/entities/account_upload.dart';
import '../../../../di/injection.dart';
import '../bloc/profile_collection_bloc.dart';
import '../bloc/profile_collection_state.dart';
import '../bloc/profile_query_bloc.dart';
import '../bloc/profile_query_event.dart';
import '../bloc/profile_query_state.dart';
import '../../../../core/design/app_design.dart';

int accountSessionGeneration(BuildContext context) =>
    context.read<AuthBloc>().sessionGeneration;
bool accountSessionMatches(BuildContext context, int generation) =>
    context.mounted &&
    context.read<AuthBloc>().sessionGeneration == generation &&
    context.read<AuthBloc>().state.status == AuthStatus.authenticated;

String accountText(
  Map<String, dynamic> item,
  List<String> keys, [
  String fallback = '',
]) {
  for (final key in keys) {
    final value = item[key];
    if (value is String && value.trim().isNotEmpty) return value;
    if (value is num) return '$value';
  }
  return fallback;
}

Map<String, dynamic> nestedAccountObject(
  Map<String, dynamic> item,
  String key,
) => item[key] is Map ? Map<String, dynamic>.from(item[key] as Map) : item;

void accountNotice(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmAccountAction(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    ) ??
    false;

class PickedAccountImage {
  const PickedAccountImage(this.file);
  final PlatformFile file;
  Future<AccountUploadFile> multipart() async =>
      AccountUploadFile(bytes: file.bytes!, filename: file.name);
}

Future<List<PickedAccountImage>> pickAccountImages({
  bool multiple = false,
  int maxBytes = 4 * 1024 * 1024,
  int maxCount = 1,
}) async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
    allowMultiple: multiple,
    withData: true,
  );
  if (result == null) return [];
  if (result.files.length > maxCount) {
    throw FormatException('Chỉ chọn tối đa $maxCount ảnh.');
  }
  for (final file in result.files) {
    if (file.bytes == null || file.size == 0) {
      throw const FormatException('Không đọc được ảnh. Vui lòng chọn lại.');
    }
    if (file.size > maxBytes) {
      throw FormatException(
        'Ảnh ${file.name} vượt quá ${maxBytes ~/ (1024 * 1024)} MB.',
      );
    }
  }
  return result.files.map(PickedAccountImage.new).toList();
}

class AccountImagePicker extends StatelessWidget {
  const AccountImagePicker({
    super.key,
    required this.label,
    required this.images,
    required this.onPick,
    this.onClear,
    this.busy = false,
  });
  final String label;
  final List<PickedAccountImage> images;
  final VoidCallback onPick;
  final VoidCallback? onClear;
  final bool busy;
  @override
  Widget build(BuildContext context) => LadoCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.titleSmall),
            ),
            if (images.isNotEmpty)
              TextButton(
                onPressed: busy ? null : onClear,
                child: const Text('Bỏ chọn'),
              ),
          ],
        ),
        if (images.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: images
                  .map(
                    (image) => ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        image.file.bytes!,
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox(
                          width: 88,
                          height: 88,
                          child: Icon(Icons.broken_image_outlined),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        OutlinedButton.icon(
          onPressed: busy ? null : onPick,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(images.isEmpty ? 'Chọn ảnh' : 'Đổi ảnh'),
        ),
      ],
    ),
  );
}

/// Server-side page navigation works with both envelope meta and Laravel paginators.
class AccountPagedList extends StatefulWidget {
  const AccountPagedList({
    super.key,
    required this.collection,
    required this.itemBuilder,
    required this.emptyTitle,
    this.header,
  });
  final String collection;
  final Widget Function(
    BuildContext context,
    Map<String, dynamic> item,
    VoidCallback refresh,
  )
  itemBuilder;
  final String emptyTitle;
  final Widget? header;
  @override
  State<AccountPagedList> createState() => _AccountPagedListState();
}

class _AccountPagedListState extends State<AccountPagedList> {
  late final ProfileCollectionBloc _bloc;
  int get _page => _bloc.state.page;
  @override
  void initState() {
    super.initState();
    _bloc = sl<ProfileCollectionBloc>();
    _bloc.load(widget.collection);
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _refresh() {
    _bloc.load(widget.collection, page: _page);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProfileCollectionBloc, ProfileCollectionState>(
    bloc: _bloc,
    builder: (context, state) {
      if (state.status == ProfileCollectionStatus.initial ||
          state.status == ProfileCollectionStatus.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state.status == ProfileCollectionStatus.failure) {
        return LadoEmpty(
          title: 'Chưa tải được dữ liệu',
          message: state.message ?? 'Không tải được dữ liệu.',
          onRetry: _refresh,
        );
      }
      final items = state.items;
      final lastPage = state.lastPage;
      final canNext = state.hasMore;
      return RefreshIndicator(
        onRefresh: () => _bloc.load(widget.collection, page: _page),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (widget.header != null) ...[
              widget.header!,
              const SizedBox(height: 20),
            ],
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 56),
                child: LadoEmpty(
                  title: widget.emptyTitle,
                  message:
                      'Nội dung sẽ xuất hiện ở đây khi bạn bắt đầu khám phá.',
                ),
              ),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: widget.itemBuilder(context, item, _refresh),
              ),
            ),
            if (_page > 1 || canNext)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Trang trước',
                    onPressed: _page > 1
                        ? () {
                            _bloc.load(widget.collection, page: _page - 1);
                          }
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('Trang $_page${lastPage == null ? '' : ' / $lastPage'}'),
                  IconButton(
                    tooltip: 'Trang sau',
                    onPressed: canNext
                        ? () {
                            _bloc.load(widget.collection, page: _page + 1);
                          }
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
          ],
        ),
      );
    },
  );
}

class ProfileQueryView extends StatefulWidget {
  const ProfileQueryView({
    super.key,
    required this.query,
    required this.builder,
  });

  final ProfileQuery query;
  final Widget Function(
    BuildContext context,
    ProfileQueryState state,
    VoidCallback retry,
  )
  builder;

  @override
  State<ProfileQueryView> createState() => _ProfileQueryViewState();
}

class _ProfileQueryViewState extends State<ProfileQueryView> {
  late final ProfileQueryBloc _bloc = sl<ProfileQueryBloc>();

  @override
  void initState() {
    super.initState();
    _bloc.load(widget.query);
  }

  @override
  void didUpdateWidget(ProfileQueryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) _bloc.load(widget.query);
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _retry() => _bloc.load(widget.query);

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProfileQueryBloc, ProfileQueryState>(
        bloc: _bloc,
        builder: (context, state) => widget.builder(context, state, _retry),
      );
}
