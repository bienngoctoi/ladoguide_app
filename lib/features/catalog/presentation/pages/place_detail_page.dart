import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/catalog_detail_bloc.dart';
import '../bloc/catalog_detail_event.dart';
import '../bloc/catalog_detail_state.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../helpers/catalog_helpers.dart';
import 'map_page.dart';
import '../../../home/presentation/pages/weather_page.dart';
import 'review_pages.dart';
import '../../../profile/presentation/pages/claim_place_page.dart';

class PlaceDetailPage extends StatefulWidget {
  const PlaceDetailPage({super.key, required this.id});
  final String id;
  @override
  State<PlaceDetailPage> createState() => _PlaceDetailPageState();
}

class _PlaceDetailPageState extends State<PlaceDetailPage> {
  final _repository = sl<CatalogRepository>();
  late final CatalogDetailBloc _bloc = CatalogDetailBloc(
    _repository,
    currentSession: () => sl<AuthBloc>().sessionGeneration,
  );
  bool get _saving => _bloc.state.busy;
  bool? get _favorite =>
      _bloc.state.savedSession == sl<AuthBloc>().sessionGeneration
      ? _bloc.state.saved
      : null;
  String? _selectedPhoto;
  String? _resolvedId;
  String get _id => _resolvedId ?? widget.id;

  Future<void> _loadDetails() async {
    final raw = await _bloc.request(
      CatalogDetailRequested(CatalogDetailResource.place, id: widget.id),
    );
    if (!mounted || _bloc.state.status != CatalogDetailStatus.success) return;
    final resolvedId = itemId(record(raw, 'place'));
    if (resolvedId.isNotEmpty) _resolvedId = resolvedId;
    _loadFavorite();
    catalogTrack('view_location', placeId: _id);
  }

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  Future<void> _loadFavorite() async {
    if (sl<AuthBloc>().state.status != AuthStatus.authenticated) return;
    try {
      await _bloc.request(
        CatalogFavoriteRequested(_id, sl<AuthBloc>().sessionGeneration),
      );
    } catch (_) {
      // Resolve again before an explicit favorite change.
    }
  }

  Future<void> _toggleFavorite() async {
    if (_saving || !await requireCatalogLogin() || !mounted) return;
    final generation = sl<AuthBloc>().sessionGeneration;
    try {
      await _bloc.request(CatalogFavoriteToggled(_id, generation));
      if (!mounted || generation != sl<AuthBloc>().sessionGeneration) return;
      catalogTrack('favorite', placeId: _id, metadata: {'saved': _favorite});
    } catch (error) {
      if (mounted) catalogMessage(context, ErrorMessage.from(error));
    }
  }

  Future<void> _launch(String value, String scheme) async {
    if (scheme == 'tel') catalogTrack('click_phone', placeId: _id);
    final uri = scheme == 'https'
        ? Uri.tryParse(value.startsWith('http') ? value : 'https://$value')
        : Uri(scheme: scheme, path: value);
    if (uri == null ||
        !['http', 'https', 'tel', 'mailto'].contains(uri.scheme)) {
      return;
    }
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          mounted) {
        catalogMessage(context, 'Không mở được liên kết.');
      }
    } catch (e) {
      if (mounted) catalogMessage(context, ErrorMessage.from(e));
    }
  }

  @override
  Widget build(BuildContext context) => LadoPage(
    title: 'Chi tiết địa điểm',
    child: BlocBuilder<CatalogDetailBloc, CatalogDetailState>(
      bloc: _bloc,
      builder: (context, state) {
        if (state.status == CatalogDetailStatus.initial ||
            state.status == CatalogDetailStatus.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == CatalogDetailStatus.failure) {
          return LadoEmpty(
            title: 'Chưa tải được địa điểm',
            message: state.message,
            onRetry: _loadDetails,
          );
        }
        final place = record(state.data, 'place');
        final description = field(place, ['description', 'content', 'excerpt']);
        final rating = field(place, ['average_rating', 'rating']);
        final phone = field(place, ['phone', 'phone_number']);
        final website = field(place, ['website', 'website_url']);
        final gallery = <String>{
          if (itemImage(place) != null) itemImage(place)!,
          ..._gallery(place['gallery'] ?? place['images']),
        }.toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            if (gallery.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: LadoImage(
                  url: gallery.contains(_selectedPhoto)
                      ? _selectedPhoto
                      : gallery.first,
                  height: 300,
                  label: itemTitle(place),
                ),
              ),
              if (gallery.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: gallery.indexed
                        .map(
                          (entry) => Semantics(
                            button: true,
                            label: 'Xem ảnh ${entry.$1 + 1}',
                            child: InkWell(
                              onTap: () =>
                                  setState(() => _selectedPhoto = entry.$2),
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 72,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LadoImage(
                                    url: entry.$2,
                                    height: 56,
                                    label: 'Ảnh ${entry.$1 + 1}',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
            const SizedBox(height: 24),
            Text(
              itemTitle(place),
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            if (field(place, ['address']).isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  field(place, ['address']),
                  style: const TextStyle(color: LadoColors.muted),
                ),
              ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (rating.isNotEmpty)
                  Chip(
                    avatar: const Icon(
                      Icons.star_rounded,
                      color: LadoColors.ink,
                    ),
                    label: Text(
                      '$rating${place['total_reviews'] != null ? ' · ${place['total_reviews']} đánh giá' : ''}',
                    ),
                  ),
                FilledButton.icon(
                  onPressed: _saving ? null : _toggleFavorite,
                  icon: Icon(
                    _favorite == true ? Icons.bookmark : Icons.bookmark_border,
                  ),
                  label: Text(
                    _saving
                        ? 'Đang lưu…'
                        : _favorite == true
                        ? 'Đã lưu địa điểm'
                        : 'Lưu địa điểm',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MapPage(initialPlace: place),
                    ),
                  ),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Xem trên bản đồ'),
                ),
                if (phone.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _launch(phone, 'tel'),
                    icon: const Icon(Icons.call_outlined),
                    label: const Text('Liên hệ'),
                  ),
                if (website.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _launch(website, 'https'),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Website'),
                  ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => WeatherPage(placeId: _id)),
              ),
              icon: const Icon(Icons.cloud_outlined),
              label: const Text('Thời tiết ở đây'),
            ),
            const SizedBox(height: 28),
            if (description.isNotEmpty)
              HtmlWidget(
                description,
                onTapUrl: (url) async {
                  await _launch(url, 'https');
                  return true;
                },
              ),
            if (field(place, ['opening_hours']).isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: LadoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Giờ mở cửa',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(field(place, ['opening_hours'])),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            TextButton.icon(
              onPressed: () async {
                if (!await requireCatalogLogin() || !context.mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClaimPlacePage(
                      placeId: itemId(place),
                      placeTitle: itemTitle(place),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Tôi quản lý địa điểm này'),
            ),
            const SizedBox(height: 30),
            LadoSection(
              title: 'Đánh giá từ cộng đồng',
              action: 'Tất cả đánh giá',
              onAction: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ReviewListPage(placeId: _id)),
              ),
            ),
            Text(
              'Những chia sẻ từ người đã ghé qua. Bạn cũng có thể kể lại chuyến đi của mình.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                if (!await requireCatalogLogin() || !context.mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReviewEditorPage(placeId: _id),
                  ),
                );
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Viết đánh giá'),
            ),
          ],
        );
      },
    ),
  );
  List<String> _gallery(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .map(
          (v) => v is String
              ? v
              : v is Map
              ? field(Map<String, dynamic>.from(v), [
                  'url',
                  'image_url',
                  'path',
                ])
              : '',
        )
        .where((url) => url.startsWith('https://') || url.startsWith('http://'))
        .toList();
  }
}
