import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/entities/property_entity.dart';
import '../providers/favorites_provider.dart';

/// Clean, spacious mobile-native property card (Airbnb / Zillow rhythm):
/// - Clean photo with at most 1 status pill + floating heart button
/// - Crisp high-contrast text below photo (no text cluttered over images)
/// - Tapping card opens Details (no redundant "View Details" button!)
/// - Compact compare toggle icon right beside price
class PropertyCard extends ConsumerWidget {
  final PropertyEntity property;
  final VoidCallback? onTap;
  final bool compact;

  const PropertyCard({
    super.key,
    required this.property,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = context.gruha;
    final saved =
        ref.watch(favoritesProvider.select((s) => s.contains(property.id)));
    final comparing =
        ref.watch(compareSetProvider.select((s) => s.contains(property.id)));
    final hasDeal = property.isDeal &&
        property.dealPrice != null &&
        property.dealPrice! > 0 &&
        property.dealPrice! < property.price;

    final metaParts = <String>[
      if (property.bhk > 0) '${property.bhk} BHK',
      if (property.superBuiltUpArea > 0)
        '${property.superBuiltUpArea.round()} sq.ft',
      property.propertyType,
    ];

    return GruhaCard(
      elevated: true,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      onTap: onTap ?? () => context.push('/properties/${property.id}'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: compact ? 16 / 9.5 : 16 / 10,
                child: CachedNetworkImage(
                  imageUrl: property.coverImageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => const GruhaShimmer(
                    height: double.infinity,
                    borderRadius: BorderRadius.zero,
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: g.subtle,
                    alignment: Alignment.center,
                    child: GruhaIcon(GruhaIcons.home, size: 32, color: g.muted),
                  ),
                ),
              ),
              if (hasDeal || property.verified)
                Positioned(
                  top: 10,
                  left: 10,
                  child: hasDeal
                      ? GruhaBadge(
                          label: (property.dealTag?.isNotEmpty ?? false)
                              ? property.dealTag!
                              : 'DEAL',
                          tone: GruhaBadgeTone.gold,
                          solid: true,
                        )
                      : const GruhaBadge(
                          label: 'Verified',
                          tone: GruhaBadgeTone.emerald,
                          solid: true,
                          icon: GruhaIcons.shieldCheck,
                        ),
                ),
              Positioned(
                top: 10,
                right: 10,
                child: GruhaIconButton(
                  icon: saved ? GruhaIcons.heartFilled : GruhaIcons.heart,
                  circle: true,
                  size: 34,
                  iconSize: 16,
                  backgroundColor:
                      saved ? AppColors.rose600 : const Color(0x8C071E36),
                  color: const Color(0xFFFFFFFF),
                  border: Border.all(
                    color:
                        saved ? AppColors.rose600 : const Color(0x40FFFFFF),
                  ),
                  semanticLabel: saved ? 'Remove from saved' : 'Save property',
                  onPressed: () async {
                    final ok = await ref
                        .read(favoritesProvider.notifier)
                        .toggle(property.id);
                    if (!ok && context.mounted) {
                      context.showToast(
                        'Could not sync saved status. Please try again.',
                        isError: true,
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            CurrencyFormatter.formatCompact(
                              property.effectivePrice,
                            ),
                            style: context.gType.h2.copyWith(fontSize: 18),
                          ),
                          if (property.purpose == 'Rent')
                            Text(
                              ' /mo',
                              style: context.gType.caption,
                            ),
                          if (hasDeal) ...[
                            const SizedBox(width: 7),
                            Text(
                              CurrencyFormatter.formatCompact(property.price),
                              style: context.gType.caption.copyWith(
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!compact)
                      GruhaIconButton(
                        icon: GruhaIcons.scale,
                        size: 30,
                        iconSize: 14,
                        circle: true,
                        backgroundColor:
                            comparing ? g.accentSoft : g.subtle,
                        color: comparing ? AppColors.gold600 : g.muted,
                        border: Border.all(
                          color: comparing ? AppColors.gold500 : g.border,
                        ),
                        semanticLabel: comparing
                            ? 'Remove from compare'
                            : 'Add to compare',
                        onPressed: () async {
                          Haptics.selection();
                          final added = await ref
                              .read(compareSetProvider.notifier)
                              .toggle(property.id);
                          if (context.mounted) {
                            context.showToast(
                              added
                                  ? 'Added to compare'
                                  : 'Removed from compare',
                            );
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  property.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.title.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  [property.locality, property.city]
                      .where((s) => s.trim().isNotEmpty)
                      .join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.subtext.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 7),
                Text(
                  metaParts.join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.caption.copyWith(
                    color: g.body,
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
