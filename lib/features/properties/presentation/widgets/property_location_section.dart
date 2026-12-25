import '../../../../core/platform/external_actions.dart';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/entities/property_entity.dart';

/// Honest custom-UI location preview (NO fake hardcoded POIs or false
/// "Verified Pin" badge when GPS coordinates are absent!).
class PropertyLocationSection extends StatelessWidget {
  final PropertyEntity property;
  const PropertyLocationSection({super.key, required this.property});

  static const int _zoom = 15;
  static const double _tileSize = 256;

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

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final hasPin = property.hasValidCoordinates;
    final queryLabel = Uri.encodeComponent(property.fullAddress);
    final mapsUrl = hasPin
        ? 'https://www.google.com/maps/search/?api=1&query=${property.latitude},${property.longitude}'
        : 'https://www.google.com/maps/search/?api=1&query=$queryLabel';

    return GruhaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Location & Neighbourhood', style: context.gType.h3),
                    const SizedBox(height: 2),
                    Text(
                      property.fullAddress,
                      style: context.gType.subtext.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              GruhaBadge(
                label: hasPin ? 'Pinned' : 'Approx. Area',
                tone: hasPin ? GruhaBadgeTone.emerald : GruhaBadgeTone.amber,
                icon: GruhaIcons.mapPin,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasPin)
            ClipRRect(
              borderRadius: GruhaRadius.lgAll,
              child: SizedBox(
                height: 184,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (_, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    final wx = _lngToWorldX(property.longitude);
                    final wy = _latToWorldY(property.latitude);
                    final tx = (wx / _tileSize).floor();
                    final ty = (wy / _tileSize).floor();
                    final fx = wx - tx * _tileSize;
                    final fy = wy - ty * _tileSize;

                    return Stack(
                      children: [
                        for (var dx = -1; dx <= 1; dx++)
                          for (var dy = -1; dy <= 1; dy++)
                            Positioned(
                              left: w / 2 - fx + dx * _tileSize,
                              top: h / 2 - fy + dy * _tileSize,
                              width: _tileSize,
                              height: _tileSize,
                              child: CachedNetworkImage(
                                imageUrl:
                                    'https://tile.openstreetmap.org/$_zoom/${tx + dx}/${ty + dy}.png',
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.navy950,
                              borderRadius: GruhaRadius.pillAll,
                              border: Border.all(
                                color: AppColors.steel,
                                width: 1.8,
                              ),
                              boxShadow: GruhaShadows.floating,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GruhaIcon(
                                  GruhaIcons.mapPin,
                                  size: 13,
                                  color: Color(0xFFFFFFFF),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Property Pin',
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
                    );
                  },
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: g.subtle,
                borderRadius: GruhaRadius.lgAll,
                border: Border.all(color: g.border),
              ),
              child: Row(
                children: [
                  GruhaIcon(GruhaIcons.map, size: 18, color: g.muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Exact map pin not provided yet. Showing locality reference for ${property.fullAddress}.',
                      style: context.gType.subtext.copyWith(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          if (property.nearbyHubs != null &&
              property.nearbyHubs!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Nearby Landmarks & Hubs', style: context.gType.label),
            const SizedBox(height: 4),
            Text(
              property.nearbyHubs!,
              style: context.gType.subtext.copyWith(fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (hasPin)
                Expanded(
                  child: GruhaButton(
                    label: 'Copy Coords',
                    variant: GruhaButtonVariant.outline,
                    size: GruhaButtonSize.sm,
                    icon: GruhaIcons.copy,
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(
                          text:
                              '${property.latitude.toStringAsFixed(5)}, ${property.longitude.toStringAsFixed(5)}',
                        ),
                      );
                      context.showToast('Coordinates copied', isSuccess: true);
                    },
                  ),
                ),
              if (hasPin) const SizedBox(width: 8),
              Expanded(
                child: GruhaButton(
                  label: 'Get directions',
                  size: GruhaButtonSize.sm,
                  icon: GruhaIcons.navigation,
                  onPressed: () async {
                    final ok = await ExternalActions.openUrl(mapsUrl);
                    if (!ok && context.mounted) {
                      Clipboard.setData(ClipboardData(text: mapsUrl));
                      context.showToast('Map link copied', isSuccess: true);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
