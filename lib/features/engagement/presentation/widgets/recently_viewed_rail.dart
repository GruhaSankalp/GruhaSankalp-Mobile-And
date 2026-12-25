import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../properties/data/models/property_model.dart';
import '../../data/engagement_service.dart';

/// A lightweight "pick up where you left off" carousel for the home feed.
///
/// Renders nothing for signed-out users, while loading, or when the user has
/// no viewing history yet — so the feed stays calm until there is something
/// genuinely useful to show.
class RecentlyViewedRail extends ConsumerWidget {
  const RecentlyViewedRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authed = ref.watch(
      authNotifierProvider.select((s) => s.isAuthenticated),
    );
    if (!authed) return const SizedBox.shrink();

    final async = ref.watch(myRecentlyViewedProvider);
    final items = async.valueOrNull ?? const <RecentlyViewedItem>[];
    if (items.isEmpty) return const SizedBox.shrink();

    final g = context.gruha;
    final t = context.gType;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
            child: Row(
              children: [
                const GruhaIcon(
                  GruhaIcons.clock,
                  size: 16,
                  color: AppColors.steel,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Pick up where you left off', style: t.h3),
                ),
                Semantics(
                  button: true,
                  label: 'See all recently viewed properties',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.light();
                      context.push('/dashboard?tab=recent');
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'See all',
                            style: t.label.copyWith(
                              color: g.isDark ? g.accent : g.primary,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(width: 2),
                          GruhaIcon(
                            GruhaIcons.chevronRight,
                            size: 14,
                            color: g.isDark ? g.accent : g.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 164,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) => _RecentCard(item: items[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  final RecentlyViewedItem item;

  const _RecentCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final t = context.gType;
    return Semantics(
      button: true,
      label: '${item.title}, ${CurrencyFormatter.formatCompact(item.price)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptics.light();
          context.push('/properties/${item.propertyId}');
        },
        child: Container(
          width: 168,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: g.surface,
            borderRadius: GruhaRadius.xlAll,
            border: Border.all(color: g.border),
            boxShadow: g.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 96,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: PropertyModel.normalizeImageUrl(item.cover),
                      fit: BoxFit.cover,
                      placeholder: (_, __) => ColoredBox(color: g.subtle),
                      errorWidget: (_, __, ___) => ColoredBox(
                        color: context.gruha.primary,
                        child: Center(
                          child: GruhaIcon(
                            GruhaIcons.building,
                            size: 26,
                            color: context.gruha.onPrimary,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xD90B2948),
                          borderRadius: GruhaRadius.pillAll,
                        ),
                        child: Text(
                          CurrencyFormatter.formatCompact(item.price),
                          style: TextStyle(
                            fontFamily: GruhaType.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFFFFFFF),
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                child: Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.title.copyWith(
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
