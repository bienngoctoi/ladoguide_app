import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/catalog_map_bloc.dart';
import '../bloc/catalog_map_event.dart';
import '../bloc/catalog_map_state.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/base/error_message.dart';
import '../../../../core/design/app_design.dart';
import '../../../../di/injection.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../helpers/catalog_helpers.dart';
import '../widgets/place_card.dart';
import 'place_detail_page.dart';

/// A navigable map with API sourced places, routes and coordinate tools.
class MapPage extends StatefulWidget {
  const MapPage({super.key, this.initialPlace, this.tileProvider});
  final Map<String, dynamic>? initialPlace;
  final TileProvider? tileProvider;
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _controller = MapController();
  final _repository = sl<CatalogRepository>();
  final _search = TextEditingController();
  late final CatalogMapBloc _bloc = CatalogMapBloc(
    _repository,
    initialPlaces: [if (widget.initialPlace != null) widget.initialPlace!],
  );
  bool _ready = false, _locating = false, _list = false;
  bool get _loading => _bloc.state.loadingPlaces;
  bool get _routeLoading => _bloc.state.loadingRoute;
  String? _error, _routeSummary;
  String _mode = 'driving';
  double _radius = 10;
  int _generation = 0;
  LatLng? _position;
  List<Map<String, dynamic>> get _places => mapPlaces(_bloc.state.places);
  List<Map<String, dynamic>> get _clusters =>
      records(_bloc.state.clusters, ['clusters']);
  List<LatLng> _route = [];
  Map<String, dynamic>? _selected;
  late final LatLng _center =
      placeCoordinates(widget.initialPlace ?? {}) ??
      const LatLng(11.9404, 108.4583);

  @override
  void initState() {
    super.initState();
    _selected = widget.initialPlace;
  }

  @override
  void dispose() {
    _generation++;
    _bloc.close();
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadArea() async {
    if (!_ready) return;
    final generation = ++_generation;
    final bounds = _controller.camera.visibleBounds;
    final query = {
      'north': bounds.north,
      'south': bounds.south,
      'east': bounds.east,
      'west': bounds.west,
      'limit': 100,
    };
    setState(() => _error = null);
    try {
      await _bloc.request(
        CatalogMapRequested(
          CatalogMapOperation.area,
          query: {...query, 'zoom': _controller.camera.zoom.round()},
        ),
      );
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = ErrorMessage.from(error));
      }
    }
  }

  Future<void> _selectPlace(Map<String, dynamic> place) async {
    setState(() {
      _selected = place;
      _route = [];
      _routeSummary = null;
    });
    final id = itemId(place);
    if (id.isEmpty) return;
    try {
      final raw = await _bloc.request(
        CatalogMapRequested(CatalogMapOperation.place, id: id),
      );
      if (mounted && itemId(_selected ?? {}) == id) {
        setState(() => _selected = {...place, ...record(raw, 'place')});
      }
    } catch (e) {
      if (mounted) catalogMessage(context, ErrorMessage.from(e));
    }
  }

  Future<LatLng?> _locate() async {
    if (_locating) return _position;
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError(
          'Dịch vụ vị trí đang tắt. Hãy bật GPS để tìm địa điểm gần bạn.',
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw StateError(
          'Quyền vị trí đã bị tắt. Hãy mở Cài đặt ứng dụng để cho phép truy cập vị trí.',
        );
      }
      if (permission == LocationPermission.denied) {
        throw StateError(
          'Chưa được cấp quyền vị trí. Bạn vẫn có thể tìm bằng địa chỉ hoặc kéo bản đồ.',
        );
      }
      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final point = LatLng(current.latitude, current.longitude);
      if (!mounted) return null;
      setState(() => _position = point);
      if (_ready) _controller.move(point, 13);
      return point;
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is StateError ? e.message : ErrorMessage.from(e),
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _nearby({bool radiusSearch = false}) async {
    final position = _position ?? await _locate();
    if (position == null || !mounted) return;
    final generation = ++_generation;
    setState(() => _error = null);
    try {
      await _bloc.request(
        CatalogMapRequested(
          radiusSearch
              ? CatalogMapOperation.radius
              : CatalogMapOperation.nearby,
          query: {
            'lat': position.latitude,
            'lng': position.longitude,
            'radius': _radius,
          },
        ),
      );
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = ErrorMessage.from(error));
      }
    }
  }

  Future<void> _searchAddress() async {
    final value = _search.text.trim();
    if (value.isEmpty || _loading) return;
    final generation = ++_generation;
    setState(() => _error = null);
    try {
      final uri = Uri.tryParse(value);
      final isMapUrl = uri != null && ['http', 'https'].contains(uri.scheme);
      final raw = await _bloc.request(
        CatalogMapRequested(
          isMapUrl
              ? CatalogMapOperation.resolveUrl
              : CatalogMapOperation.address,
          query: isMapUrl ? {'url': value} : {'address': value},
        ),
      );
      var result = record(raw);
      LatLng? point = placeCoordinates(result);
      if (point == null) {
        for (final candidate in records(raw, [
          'results',
          'locations',
          'places',
        ])) {
          point = placeCoordinates(candidate);
          if (point != null) {
            result = candidate;
            break;
          }
        }
      }
      if (!mounted || generation != _generation) return;
      if (point == null) {
        throw StateError('Không tìm được tọa độ. Hãy thử địa chỉ cụ thể hơn.');
      }
      _controller.move(point, 15);
      final resolved = result;
      catalogMessage(
        context,
        field(resolved, [
          'formatted_address',
          'address',
          'name',
        ], 'Đã tìm thấy tọa độ trên bản đồ.'),
      );
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = e is StateError ? e.message : ErrorMessage.from(e),
        );
      }
    }
    if (mounted && generation == _generation && _error == null) _loadArea();
  }

  Future<void> _reverse(LatLng point) async {
    try {
      final raw = await _bloc.request(
        CatalogMapRequested(
          CatalogMapOperation.reverse,
          query: {'lat': point.latitude, 'lng': point.longitude},
        ),
      );
      if (!mounted) return;
      final address = field(record(raw), [
        'formatted_address',
        'address',
        'display_name',
        'name',
      ], 'Chưa có thông tin địa chỉ.');
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(address, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                SelectableText(
                  '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _controller.move(point, 15);
                    _loadArea();
                  },
                  child: const Text('Khám phá quanh đây'),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        catalogMessage(
          context,
          e is StateError ? e.message : ErrorMessage.from(e),
        );
      }
    }
  }

  Future<void> _getRoute() async {
    if (_routeLoading) return;
    final destination = placeCoordinates(_selected ?? {});
    final selectedId = itemId(_selected ?? {});
    final mode = _mode;
    catalogTrack('click_map', placeId: itemId(_selected ?? {}));
    if (destination == null) return;
    final from = _position ?? await _locate();
    if (from == null || !mounted) return;
    setState(() {
      _route = [];
      _routeSummary = null;
      _error = null;
    });
    try {
      final raw = await _bloc.request(
        CatalogMapRequested(
          CatalogMapOperation.route,
          query: {
            'from_lat': from.latitude,
            'from_lng': from.longitude,
            'to_lat': destination.latitude,
            'to_lng': destination.longitude,
            'mode': mode,
          },
        ),
      );
      final result = record(raw);
      final points = routeCoordinates(raw);
      if (!mounted || itemId(_selected ?? {}) != selectedId || _mode != mode) {
        return;
      }
      setState(() {
        _route = points;
        _routeSummary = [
          field(result, ['distance_text', 'distance']),
          field(result, ['duration_text', 'duration']),
        ].where((s) => s.isNotEmpty).join(' · ');
      });
      if (points.isNotEmpty) {
        _controller.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.all(60),
          ),
        );
      } else {
        catalogMessage(
          context,
          'Máy chủ chưa cung cấp đường đi để hiển thị. Bạn có thể mở ứng dụng bản đồ để chỉ đường.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is StateError ? e.message : ErrorMessage.from(e),
        );
      }
    }
  }

  Future<void> _externalDirections() async {
    final destination = placeCoordinates(_selected ?? {});
    if (destination == null) return;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${destination.latitude},${destination.longitude}',
      'travelmode': _mode,
    });
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          mounted) {
        catalogMessage(context, 'Không mở được ứng dụng bản đồ.');
      }
    } catch (e) {
      if (mounted) {
        catalogMessage(
          context,
          e is StateError ? e.message : ErrorMessage.from(e),
        );
      }
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<CatalogMapBloc, CatalogMapState>(
    bloc: _bloc,
    builder: (context, state) => LadoPage(
      title: 'Bản đồ khám phá',
      subtitle: 'Kéo bản đồ để khám phá. Giữ một điểm để xem địa chỉ.',
      actions: [
        IconButton(
          tooltip: _list ? 'Hiển thị bản đồ' : 'Hiển thị danh sách dễ đọc',
          onPressed: () => setState(() => _list = !_list),
          icon: Icon(_list ? Icons.map_outlined : Icons.view_list_outlined),
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _search,
              onSubmitted: (_) => _searchAddress(),
              decoration: InputDecoration(
                hintText: 'Địa chỉ hoặc liên kết Google Maps',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Tìm địa chỉ',
                  onPressed: _loading ? null : _searchAddress,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.my_location, size: 18),
                    label: Text(_locating ? 'Đang định vị…' : 'Vị trí của tôi'),
                    onPressed: _locating ? null : _locate,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    label: const Text('Gần tôi'),
                    onPressed: _loading ? null : _nearby,
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    label: Text('Bán kính ${_radius.round()} km'),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) => StatefulBuilder(
                        builder: (context, update) => AlertDialog(
                          title: const Text('Tìm quanh vị trí của bạn'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${_radius.round()} km'),
                              Slider(
                                value: _radius,
                                min: 1,
                                max: 100,
                                divisions: 99,
                                label: '${_radius.round()} km',
                                onChanged: (v) => update(() => _radius = v),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text('Đóng'),
                            ),
                            FilledButton(
                              onPressed: () {
                                Navigator.pop(dialogContext);
                                _nearby(radiusSearch: true);
                              },
                              child: const Text('Tìm địa điểm'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          if (_error != null)
            Material(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _error!,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng thông báo',
                      onPressed: () => setState(() => _error = null),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: IndexedStack(
              index: _list ? 1 : 0,
              children: [
                Stack(
                  children: [
                    FlutterMap(
                      mapController: _controller,
                      options: MapOptions(
                        initialCenter: _center,
                        initialZoom: 12,
                        onMapReady: () {
                          _ready = true;
                          _loadArea();
                        },
                        onLongPress: (_, point) => _reverse(point),
                      ),
                      children: [
                        TileLayer(
                          tileProvider: widget.tileProvider,
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.ladoguide.ladoguide_app',
                          errorTileCallback: (_, __, ___) {},
                        ),
                        if (_route.isNotEmpty)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: _route,
                                color: LadoColors.ink,
                                strokeWidth: 5,
                              ),
                            ],
                          ),
                        MarkerLayer(
                          markers: [
                            if (_position != null)
                              Marker(
                                point: _position!,
                                width: 24,
                                height: 24,
                                child: const Icon(
                                  Icons.my_location,
                                  color: Colors.blue,
                                  size: 24,
                                ),
                              ),
                            ..._places
                                .where((p) => placeCoordinates(p) != null)
                                .map(
                                  (place) => Marker(
                                    point: placeCoordinates(place)!,
                                    width: 48,
                                    height: 48,
                                    child: Semantics(
                                      label: itemTitle(place),
                                      button: true,
                                      child: IconButton(
                                        tooltip: itemTitle(place),
                                        onPressed: () => _selectPlace(place),
                                        icon: Icon(
                                          Icons.location_on,
                                          color:
                                              itemId(_selected ?? {}) ==
                                                  itemId(place)
                                              ? const Color(0xFF7B4F2B)
                                              : LadoColors.ink,
                                          size: 40,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ..._clusters
                                .where(
                                  (c) =>
                                      placeCoordinates(c) != null &&
                                      (num.tryParse(
                                                field(c, [
                                                  'count',
                                                  'point_count',
                                                ], '0'),
                                              ) ??
                                              0) >
                                          1,
                                )
                                .map(
                                  (cluster) => Marker(
                                    point: placeCoordinates(cluster)!,
                                    width: 44,
                                    height: 44,
                                    child: Semantics(
                                      label:
                                          '${field(cluster, ['count', 'point_count'])} địa điểm',
                                      button: true,
                                      child: InkWell(
                                        onTap: () {
                                          _controller.move(
                                            placeCoordinates(cluster)!,
                                            _controller.camera.zoom + 2,
                                          );
                                          _loadArea();
                                        },
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: LadoColors.ink,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            field(cluster, [
                                              'count',
                                              'point_count',
                                            ]),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                        RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution(
                              'OpenStreetMap contributors',
                              onTap: () => launchUrl(
                                Uri.parse(
                                  'https://www.openstreetmap.org/copyright',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: Center(
                        child: FilledButton.tonalIcon(
                          onPressed: _loading ? null : _loadArea,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tìm trong khu vực này'),
                        ),
                      ),
                    ),
                    if (_selected != null)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 32,
                        child: _selectedCard(),
                      ),
                  ],
                ),
                _buildList(),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildList() => _places.isEmpty
      ? LadoEmpty(
          title: _loading
              ? 'Đang tìm địa điểm…'
              : 'Chưa có địa điểm trong khu vực',
          message: 'Thử kéo bản đồ hoặc tăng bán kính tìm kiếm.',
          onRetry: _loadArea,
        )
      : ListView(
          padding: const EdgeInsets.all(16),
          children: _places.map((place) => PlaceCard(place: place)).toList(),
        );
  Widget _selectedCard() => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 280),
    child: SingleChildScrollView(
      child: LadoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    itemTitle(_selected!),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng địa điểm',
                  onPressed: () => setState(() {
                    _selected = null;
                    _route = [];
                  }),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (field(_selected!, ['address']).isNotEmpty)
              Text(
                field(_selected!, ['address']),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (itemId(_selected!).isNotEmpty)
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PlaceDetailPage(id: itemId(_selected!)),
                      ),
                    ),
                    child: const Text('Xem địa điểm'),
                  ),
                if (placeCoordinates(_selected!) != null)
                  TextButton.icon(
                    onPressed: _routeLoading ? null : _getRoute,
                    icon: const Icon(Icons.route),
                    label: Text(
                      _routeLoading ? 'Đang tìm đường…' : 'Chỉ đường',
                    ),
                  ),
                TextButton(
                  onPressed: _externalDirections,
                  child: const Text('Mở Google Maps'),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: ['driving', 'walking', 'cycling']
                  .map(
                    (mode) => ChoiceChip(
                      label: Text(
                        {
                          'driving': 'Ô tô',
                          'walking': 'Đi bộ',
                          'cycling': 'Xe đạp',
                        }[mode]!,
                      ),
                      selected: _mode == mode,
                      onSelected: (_) {
                        setState(() {
                          _mode = mode;
                          _route = [];
                          _routeSummary = null;
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
            if (_routeSummary?.isNotEmpty == true) Text(_routeSummary!),
          ],
        ),
      ),
    ),
  );
}

LatLng? placeCoordinates(Map<String, dynamic> place) {
  final latitude = double.tryParse(field(place, ['lat', 'latitude']));
  final longitude = double.tryParse(field(place, ['lng', 'lon', 'longitude']));
  if (latitude != null &&
      longitude != null &&
      latitude.abs() <= 90 &&
      longitude.abs() <= 180) {
    return LatLng(latitude, longitude);
  }
  for (final key in ['location', 'coordinates', 'geometry', 'center']) {
    final child = place[key];
    if (child is Map) {
      final point = placeCoordinates(Map<String, dynamic>.from(child));
      if (point != null) return point;
    }
    if (child is List && child.length >= 2) {
      final lng = double.tryParse('${child[0]}');
      final lat = double.tryParse('${child[1]}');
      if (lat != null && lng != null && lat.abs() <= 90 && lng.abs() <= 180) {
        return LatLng(lat, lng);
      }
    }
  }
  return null;
}

List<Map<String, dynamic>> mapPlaces(dynamic raw) {
  final values = records(raw, ['places', 'features', 'locations']);
  return values.map((value) {
    if (value['properties'] is Map) {
      return {
        ...Map<String, dynamic>.from(value['properties']),
        'geometry': value['geometry'],
      };
    }
    return value;
  }).toList();
}

/// Decode only coordinate arrays actually provided by the route service.
List<LatLng> routeCoordinates(dynamic raw) {
  if (raw is Map) {
    final geometry = raw['geometry'];
    if (geometry is Map && geometry['coordinates'] is List) {
      return _routeArray(geometry['coordinates']);
    }
    if (raw['coordinates'] is List) return _routeArray(raw['coordinates']);
    if (raw['points'] is List) return _routeArray(raw['points']);
    for (final key in ['data', 'route', 'routes']) {
      final value = raw[key];
      if (value is Map) {
        final result = routeCoordinates(value);
        if (result.isNotEmpty) return result;
      } else if (value is List) {
        for (final route in value) {
          final result = routeCoordinates(route);
          if (result.isNotEmpty) return result;
        }
      }
    }
  }
  return [];
}

List<LatLng> _routeArray(dynamic raw) => (raw as List)
    .map(
      (point) => point is Map
          ? placeCoordinates(Map<String, dynamic>.from(point))
          : point is List && point.length >= 2
          ? placeCoordinates({'coordinates': point})
          : null,
    )
    .whereType<LatLng>()
    .toList();
