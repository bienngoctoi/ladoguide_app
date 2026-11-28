import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/catalog_bloc.dart';
import '../bloc/catalog_state.dart';
import '../bloc/catalog_detail_bloc.dart';
import '../bloc/catalog_detail_event.dart';
import '../bloc/catalog_detail_state.dart';
import '../bloc/catalog_event.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../helpers/catalog_helpers.dart';

class VoucherListPage extends StatefulWidget {
  const VoucherListPage({super.key, this.saved = false});
  final bool saved;
  @override
  State<VoucherListPage> createState() => _VoucherListPageState();
}

class _VoucherListPageState extends State<VoucherListPage> {
  final _search = TextEditingController();
  final _repository = sl<CatalogRepository>();
  Timer? _debounce;
  List<Map<String, dynamic>> get _areas =>
      _bloc.state.filters['areas'] ?? const [];
  List<Map<String, dynamic>> get _types =>
      _bloc.state.filters['types'] ?? const [];
  String? _area, _type;

  late final CatalogBloc _bloc = CatalogBloc(
    _repository,
    resource: widget.saved
        ? CatalogResource.savedVouchers
        : CatalogResource.vouchers,
  );
  List<Map<String, dynamic>> get _vouchers => _bloc.state.items;
  bool get _loading =>
      _bloc.state.status == CatalogStatus.initial ||
      _bloc.state.status == CatalogStatus.loading;
  bool get _more => _bloc.state.loadingMore;
  bool get _hasMore => _bloc.state.hasMore;
  String? get _error => _bloc.state.message;
  @override
  void initState() {
    super.initState();
    _load();
    if (!widget.saved) _loadFilters();
  }

  void _loadFilters() => _bloc.add(const CatalogFiltersRequested());

  @override
  void dispose() {
    _search.dispose();
    _debounce?.cancel();

    _bloc.close();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (widget.saved && !await requireCatalogLogin()) {
      if (mounted) {
        _bloc.add(const CatalogAccessDenied('Đăng nhập để xem ưu đãi đã lưu.'));
      }
      return;
    }
    if (!mounted) return;
    await _bloc.request({
      if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
      if (_area != null) 'area_id': _area,
      if (_type != null) 'type_id': _type,
    }, more: more);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<CatalogBloc, CatalogState>(
    bloc: _bloc,
    builder: (context, state) => LadoPage(
      title: widget.saved ? 'Ưu đãi đã lưu' : 'Ưu đãi địa phương',
      subtitle: widget.saved ? null : 'Ưu đãi từ những địa điểm quanh bạn.',
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!widget.saved) ...[
              TextField(
                controller: _search,
                decoration: const InputDecoration(
                  hintText: 'Tìm ưu đãi…',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (_) {
                  _debounce?.cancel();
                  _bloc.invalidate();
                  _debounce = Timer(const Duration(milliseconds: 400), _load);
                },
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _filter('Khu vực', _areas, _area, (value) => _area = value),
                  _filter('Loại hình', _types, _type, (value) => _type = value),
                ],
              ),
              const SizedBox(height: 24),
            ],
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null && _vouchers.isEmpty)
              LadoEmpty(
                title: 'Chưa tải được ưu đãi',
                message: _error,
                onRetry: _load,
              )
            else if (_vouchers.isEmpty)
              const LadoEmpty(
                title: 'Chưa có ưu đãi',
                message: 'Quay lại sau để khám phá ưu đãi mới.',
              )
            else
              ..._vouchers.map((raw) {
                final voucher = record(raw, 'voucher');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: LadoCard(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              VoucherDetailPage(id: itemId(voucher)),
                        ),
                      );
                      if (widget.saved && mounted) _load();
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (itemImage(voucher) != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: LadoImage(
                              url: itemImage(voucher),
                              height: 180,
                            ),
                          ),
                        const SizedBox(height: 14),
                        const Icon(
                          Icons.local_offer_outlined,
                          color: LadoColors.ink,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          itemTitle(voucher),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (field(voucher, ['code']).isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              field(voucher, ['code']),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2,
                              ),
                            ),
                          ),
                        if (field(voucher, [
                          'expires_at',
                          'end_date',
                          'valid_until',
                        ]).isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              'Hết hạn: ${field(voucher, ['expires_at', 'end_date', 'valid_until'])}',
                              style: const TextStyle(color: LadoColors.muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            if (_error != null && _vouchers.isNotEmpty) Text(_error!),
            if (_hasMore && !_loading)
              OutlinedButton(
                onPressed: _more ? null : () => _load(more: true),
                child: Text(_more ? 'Đang tải…' : 'Xem thêm ưu đãi'),
              ),
          ],
        ),
      ),
    ),
  );
  Widget _filter(
    String title,
    List<Map<String, dynamic>> values,
    String? selected,
    ValueChanged<String?> onChanged,
  ) {
    final options = <String, Map<String, dynamic>>{
      for (final v in values)
        if (itemId(v).isNotEmpty) itemId(v): v,
    };
    return SizedBox(
      width: 170,
      child: DropdownButtonFormField<String>(
        initialValue: selected,
        isExpanded: true,
        decoration: InputDecoration(labelText: title),
        items: [
          const DropdownMenuItem<String>(value: null, child: Text('Tất cả')),
          ...options.entries.map(
            (e) => DropdownMenuItem(
              value: e.key,
              child: Text(itemTitle(e.value), overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        onChanged: (v) {
          setState(() => onChanged(v));
          _load();
        },
      ),
    );
  }
}

class VoucherDetailPage extends StatefulWidget {
  const VoucherDetailPage({super.key, required this.id});
  final String id;
  @override
  State<VoucherDetailPage> createState() => _VoucherDetailPageState();
}

class _VoucherDetailPageState extends State<VoucherDetailPage> {
  late final CatalogDetailBloc _bloc = CatalogDetailBloc(
    sl<CatalogRepository>(),
    currentSession: () => sl<AuthBloc>().sessionGeneration,
  );
  bool get _busy => _bloc.state.busy;
  bool? get _saved =>
      _bloc.state.savedSession == sl<AuthBloc>().sessionGeneration
      ? _bloc.state.saved
      : null;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _load() => _bloc.request(
    CatalogDetailRequested(CatalogDetailResource.voucher, id: widget.id),
  );

  Future<void> _toggle() async {
    if (_busy || !await requireCatalogLogin() || !mounted) return;
    final generation = sl<AuthBloc>().sessionGeneration;
    try {
      final raw = await _bloc.request(
        CatalogVoucherToggled(widget.id, generation),
      );
      if (!mounted || generation != sl<AuthBloc>().sessionGeneration) return;
      final result = record(raw);
      if (_saved == null) _load();
      catalogMessage(
        context,
        field(
          result,
          ['message'],
          raw is Map
              ? field(Map<String, dynamic>.from(raw), [
                  'message',
                ], 'Đã cập nhật ưu đãi đã lưu.')
              : 'Đã cập nhật ưu đãi đã lưu.',
        ),
      );
    } catch (e) {
      if (mounted) catalogMessage(context, ErrorMessage.from(e));
    }
  }

  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Chi tiết ưu đãi',
    child: BlocBuilder<CatalogDetailBloc, CatalogDetailState>(
      bloc: _bloc,
      builder: (context, state) {
        if (state.status == CatalogDetailStatus.initial ||
            state.status == CatalogDetailStatus.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == CatalogDetailStatus.failure) {
          return LadoEmpty(
            title: 'Chưa tải được ưu đãi',
            message: state.message,
            onRetry: _load,
          );
        }
        final voucher = record(state.data, 'voucher');
        final bool? saved =
            _saved ??
            (voucher['is_saved'] is bool
                ? voucher['is_saved'] as bool
                : voucher['saved'] is bool
                ? voucher['saved'] as bool
                : null);
        final code = field(voucher, ['code']);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (itemImage(voucher) != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: LadoImage(url: itemImage(voucher), height: 240),
              ),
            const SizedBox(height: 24),
            Text(
              itemTitle(voucher),
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 20),
            if (code.isNotEmpty)
              LadoCard(
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        code,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sao chép mã',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        catalogMessage(context, 'Đã sao chép mã ưu đãi.');
                      },
                      icon: const Icon(Icons.copy_outlined),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            HtmlWidget(field(voucher, ['description', 'content'])),
            if (field(voucher, [
              'terms',
              'terms_and_conditions',
              'conditions',
            ]).isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Điều kiện sử dụng',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              HtmlWidget(
                field(voucher, ['terms', 'terms_and_conditions', 'conditions']),
              ),
            ],
            if (field(voucher, [
              'expires_at',
              'end_date',
              'valid_until',
            ]).isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Hết hạn: ${field(voucher, ['expires_at', 'end_date', 'valid_until'])}',
                ),
              ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _busy ? null : _toggle,
              icon: Icon(
                saved == true ? Icons.bookmark : Icons.bookmark_outline,
              ),
              label: Text(
                _busy
                    ? 'Đang cập nhật…'
                    : saved == true
                    ? 'Bỏ lưu ưu đãi'
                    : 'Lưu / bỏ lưu ưu đãi',
              ),
            ),
          ],
        );
      },
    ),
  );
}
