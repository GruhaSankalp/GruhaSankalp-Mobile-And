import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/entities/property_entity.dart';
import '../providers/favorites_provider.dart';

/// Compact list row: photo on the left, details on the right.
class PropertyRow extends ConsumerWidget {
  final PropertyEntity property;

  const PropertyRow({super.key, required this.property});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = context.gruha;
    final meta = [
      if (property.bhk > 0) '${property.bhk} BHK',
      if (property.superBuiltUpArea > 0)
        '${property.superBuiltUpArea.round()} sq.ft',
    ].join('  ·  ');

    return GruhaCard(
      padding: const EdgeInsets.all(10),
      onTap: () => context.push('/properties/${property.id}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: GruhaRadius.mdAll,
            child: SizedBox(
              width: 92,
              height: 92,
              child: CachedNetworkImage(
                imageUrl: property.coverImageUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => ColoredBox(color: g.subtle),
                errorWidget: (_, __, ___) => ColoredBox(
                  color: g.subtle,
                  child: Center(
                    child: GruhaIcon(GruhaIcons.home, size: 26, color: g.muted),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.title,
                ),
                const SizedBox(height: 4),
                Text(
                  property.locality,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.subtext,
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.gType.subtext,
                  ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.formatCompact(property.effectivePrice),
                  style: context.gType.h3,
                ),
              ],
            ),
          ),
          GruhaIconButton(
            icon: GruhaIcons.heartFilled,
            circle: true,
            size: 34,
            iconSize: 16,
            color: g.heading,
            semanticLabel: 'Remove from saved',
            onPressed: () async {
              final ok = await ref
                  .read(favoritesProvider.notifier)
                  .toggle(property.id);
              if (!ok && context.mounted) {
                context.showToast('Could not update saved homes', isError: true);
              }
            },
          ),
        ],
      ),
    );
  }
}
