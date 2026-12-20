import 'dart:async';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/haptics.dart';
import '../../../engagement/data/engagement_service.dart';

/// Custom-UI location search + tap-to-pin OSM map picker matching web
/// `PropertyLocationPicker.tsx` (zero Material widgets).
class PropertyLocationPickerCard extends ConsumerStatefulWidget {
  final String city;
  final double latitude;
  final double longitude;
  final void Function({
    required double latitude,
    required double longitude,
    String? address,
    String? locality,
    String? city,
  }) onLocationChanged;

  const PropertyLocationPickerCard({
    super.key,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.onLocationChanged,
  });

  @override
  ConsumerState<PropertyLocationPickerCard> createState() =>
      _PropertyLocationPickerCardState();
}

class _PropertyLocationPickerCardState
    extends ConsumerState<PropertyLocationPickerCard> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<GeocodeResult> _results = const [];
  bool _searching = false;
  bool _reversing = false;
  String? _status;

  static const int _zoom = 15;
  static const double _tileSize = 256;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  double _latToWorldY(double lat) {
    final rad = lat * math.pi / 180.0;
    final n = math.pow(2.0, _zoom).toDouble();
    return (1.0 - math.log(math.tan(rad) + 1.0 / math.cos(rad)) / math.pi) /
        2.0 *
        n *
        _tileSize;
  }

  double _lngToWorldX(double lng) {
    final n = math.pow(2.0, _zoom).toDouble();
    return (lng + 180.0) / 360.0 * n * _tileSize;
  }

  double _worldYToLat(double worldY) {
    final n = math.pow(2.0, _zoom).toDouble();
    final mercN = math.pi - 2.0 * math.pi * (worldY / (n * _tileSize));
    return 180.0 / math.pi * math.atan(0.5 * (math.exp(mercN) - math.exp(-mercN)));
  }

  double _worldXToLng(double worldX) {
    final n = math.pow(2.0, _zoom).toDouble();
    return (worldX / (n * _tileSize)) * 360.0 - 180.0;
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 3) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 380), () async {
      if (!mounted) return;
      setState(() => _searching = true);
      try {
        final hits = await ref
            .read(engagementServiceProvider)
            .geocode(q, city: widget.city);
        if (!mounted) return;
        setState(() {
          _results = hits;
          _searching = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _results = const [];
          _searching = false;
        });
      }
    });
  }

  void _selectHit(GeocodeResult hit) {
    Haptics.selection();
    setState(() {
      _results = const [];
      _searchCtrl.text = hit.displayName;
      _status = 'Selected: ${hit.locality ?? hit.city ?? 'Pinned location'}';
    });
    widget.onLocationChanged(
      latitude: hit.latitude,
      longitude: hit.longitude,
      address: hit.displayName,
      locality: hit.locality ?? hit.road,
      city: hit.city,
    );
  }

  Future<void> _handleMapTap(TapUpDetails details, double w, double h) async {
    Haptics.light();
    final centerX = _lngToWorldX(widget.longitude);
    final centerY = _latToWorldY(widget.latitude);
    final nextLat =
        _worldYToLat(centerY + details.localPosition.dy - h / 2).clamp(-85.0, 85.0);
    final nextLng =
        _worldXToLng(centerX + details.localPosition.dx - w / 2).clamp(-180.0, 180.0);

    setState(() {
      _reversing = true;
      _status = 'Resolving address from map pin…';
    });
    widget.onLocationChanged(latitude: nextLat, longitude: nextLng);

    final rev = await ref
        .read(engagementServiceProvider)
        .reverseGeocode(nextLat, nextLng);
    if (!mounted) return;
    if (rev != null) {
      widget.onLocationChanged(
        latitude: nextLat,
        longitude: nextLng,
        address: rev.displayName,
        locality: rev.locality ?? rev.road,
        city: rev.city,
      );
      setState(() {
        _reversing = false;
        _status = 'Pinned: ${[rev.locality, rev.city].whereType<String>().where((s) => s.isNotEmpty).join(', ')}';
      });
    } else {
      setState(() {
        _reversing = false;
        _status = 'Pinned (${nextLat.toStringAsFixed(4)}, ${nextLng.toStringAsFixed(4)})';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final centerTileX = (_lngToWorldX(widget.longitude) / _tileSize).floor();
    final centerTileY = (_latToWorldY(widget.latitude) / _tileSize).floor();
    final fracX = _lngToWorldX(widget.longitude) - centerTileX * _tileSize;
    final fracY = _latToWorldY(widget.latitude) - centerTileY * _tileSize;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GruhaTextField(
          controller: _searchCtrl,
          label: 'Pin exact location on map',
          hint: 'Search street or landmark in ${widget.city}…',
          prefixIcon: GruhaIcons.search,
          onChanged: _onSearchChanged,
          suffix: _searching
              ? const GruhaSpinner(size: 15, strokeWidth: 2)
              : (_searchCtrl.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();
                        setState(() => _results = const []);
                      },
                      child: GruhaIcon(GruhaIcons.close, size: 15, color: g.muted),
                    )
                  : null),
        ),
        if (_results.isNotEmpty) ...[
          const SizedBox(height: 6),
          GruhaCard(
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < _results.length; i++) ...[
                  GruhaListRow(
                    leading: const GruhaIcon(
                      GruhaIcons.mapPin,
                      size: 16,
                      color: AppColors.gold600,
                    ),
                    title: _results[i].displayName,
                    subtitle: [
                      _results[i].locality,
                      _results[i].city,
                      _results[i].state,
                    ].whereType<String>().where((s) => s.isNotEmpty).join(', '),
                    onTap: () => _selectHit(_results[i]),
                  ),
                  if (i < _results.length - 1) const GruhaDivider(),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: GruhaRadius.xlAll,
          child: Container(
            height: 192,
            width: double.infinity,
            decoration: BoxDecoration(
              color: g.subtle,
              border: Border.all(color: g.border),
              borderRadius: GruhaRadius.xlAll,
            ),
            child: LayoutBuilder(
              builder: (_, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return GestureDetector(
                  onTapUp: (d) => _handleMapTap(d, w, h),
                  child: Stack(
                    children: [
                      for (var dx = -1; dx <= 1; dx++)
                        for (var dy = -1; dy <= 1; dy++)
                          Positioned(
                            left: w / 2 - fracX + dx * _tileSize,
                            top: h / 2 - fracY + dy * _tileSize,
                            width: _tileSize,
                            height: _tileSize,
                            child: CachedNetworkImage(
                              imageUrl:
                                  'https://tile.openstreetmap.org/$_zoom/${centerTileX + dx}/${centerTileY + dy}.png',
                              httpHeaders: const {
                                'User-Agent': 'GruhaSankalpMobile/1.0',
                              },
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) =>
                                  ColoredBox(color: g.subtle),
                            ),
                          ),
                      Center(
                        child: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.navy950,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.gold500, width: 2.5),
                            boxShadow: GruhaShadows.floating,
                          ),
                          child: const GruhaIcon(
                            GruhaIcons.mapPin,
                            size: 16,
                            color: AppColors.gold400,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC071E36),
                            borderRadius: GruhaRadius.pillAll,
                          ),
                          child: const Text(
                            'Tap map to move pin',
                            style: TextStyle(
                              fontFamily: GruhaType.fontFamily,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFFFFFFF),
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                      if (_reversing)
                        Positioned(
                          bottom: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.navy950,
                              borderRadius: GruhaRadius.pillAll,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GruhaSpinner(size: 11, color: AppColors.gold400, strokeWidth: 2),
                                SizedBox(width: 6),
                                Text(
                                  'Resolving address…',
                                  style: TextStyle(
                                    fontFamily: GruhaType.fontFamily,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFFFFFFF),
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            GruhaIcon(GruhaIcons.crosshair, size: 13, color: g.muted),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                _status ??
                    '${widget.latitude.toStringAsFixed(5)}, ${widget.longitude.toStringAsFixed(5)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.gType.caption,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
