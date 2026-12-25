import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../shared/widgets/main_scaffold_nav.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../engagement/data/engagement_service.dart';
import '../../../engagement/presentation/widgets/notifications_sheet.dart';
import '../../domain/entities/property_entity.dart';
import '../../domain/repositories/property_repository.dart';
import '../providers/app_prefs_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/property_provider.dart';
import '../widgets/filter_modal.dart';
import '../widgets/property_card.dart';

/// Clean, native mobile discovery Home screen (inspired by Airbnb / Zillow).
/// Strictly discovery-first — NO web marketing hero, SEO blurbs, FAQs,
/// how-to-list steps, duplicate AI banner, or footer callback form.
/// Secondary items live in their proper mobile places:
///   - Gruha AI       → center bottom-nav button
///   - Post / Pricing → Profile & Seller Hub
///   - Guides / Blog  → Profile → Guides & Blog
///   - FAQ / Callback → Profile → Help, Support & Legal
class HomeFeedScreen extends ConsumerStatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  ConsumerState<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends ConsumerState<HomeFeedScreen> {
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    TabScrollRegistry.register(0, _scrollCtrl);
  }

  @override
  void dispose() {
    TabScrollRegistry.unregister(0, _scrollCtrl);
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCity() async {
    final cities = await ref.read(citiesProvider.future);
    if (!mounted) return;
    final current = ref.read(appPrefsProvider).selectedCity;
    final picked = await showGruhaSheet<String>(
      context,
      maxHeightFactor: 0.62,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose City', style: context.gType.h2),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: cities.length,
                separatorBuilder: (_, __) => const GruhaDivider(),
                itemBuilder: (_, i) {
                  final c = cities[i];
                  return GruhaListRow(
                    title: c,
                    trailing: c == current
                        ? GruhaIcon(
                            GruhaIcons.checkCircle,
                            size: 18,
                            color: context.gruha.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(c),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null) {
      await ref.read(appPrefsProvider.notifier).setCity(picked);
      ref.read(selectedCorridorProvider.notifier).state = 'All';
      ref.read(homeFilterProvider.notifier).state =
          const PropertyFilterCriteria();
      ref.read(featuredCityProvider.notifier).state = picked;
    }
  }

  void _openCategory(String category) {
    final city = ref.read(appPrefsProvider).selectedCity;
    ref.read(propertyFilterProvider.notifier).state = PropertyFilterCriteria(
      category: category,
      purpose: (category == 'Rent' || category == 'PG')
          ? 'Rent'
          : (category == 'Buy' || category == 'Plots' ? 'Buy' : null),
      city: city,
      page: 1,
      pageSize: 12,
    );
    context.go('/search');
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final city = ref.watch(appPrefsProvider.select((p) => p.selectedCity));
    final authed =
        ref.watch(authNotifierProvider.select((a) => a.isAuthenticated));
    final notifs =
        authed ? ref.watch(myNotificationsProvider).valueOrNull : null;
    final unreadCount = notifs?.where((n) => !n.isRead).length ?? 0;

    final homeFeedAsync = ref.watch(homeFeedProvider);
    final homePropsAsync = ref.watch(homePropertiesPageProvider);
    final filter = ref.watch(homeFilterProvider);
    final corridors =
        ref.watch(localitiesProvider(city)).valueOrNull ?? const <String>[];
    final selectedCorridor = ref.watch(selectedCorridorProvider);
    final compareCount = ref.watch(compareSetProvider.select((s) => s.length));
    final topPad = MediaQuery.paddingOf(context).top;

    return GruhaScaffold(
      floatingAction: compareCount >= 2
          ? Positioned(
              right: 16,
              bottom: 94 + MediaQuery.paddingOf(context).bottom,
              child: GruhaFab(
                label: 'Compare ($compareCount)',
                icon: GruhaIcons.scale,
                onPressed: () => context.push('/compare'),
              ),
            )
          : null,
      body: GruhaPullToRefresh(
        onRefresh: () async {
          ref.invalidate(homeFeedProvider);
          ref.invalidate(homePropertiesPageProvider);
          if (authed) ref.invalidate(myNotificationsProvider);
          await ref.read(homePropertiesPageProvider.future);
        },
        child: ListView(
          controller: _scrollCtrl,
          padding: EdgeInsets.fromLTRB(0, topPad + 10, 0, 112),
          children: [
            // ── Minimal Header: City Selector + Bell ───────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.selection();
                      _pickCity();
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Location',
                              style: context.gType.subtext,
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  city,
                                  style: context.gType.h2,
                                ),
                                const SizedBox(width: 3),
                                GruhaIcon(
                                  GruhaIcons.chevronDown,
                                  size: 14,
                                  color: g.heading,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GruhaIconButton(
                    icon: GruhaIcons.sparkles,
                    circle: true,
                    size: 40,
                    iconSize: 18,
                    onPressed: () => context.push('/gruha-ai'),
                    semanticLabel: 'Ask Gruha AI',
                  ),
                  const SizedBox(width: 8),
                  GruhaIconButton(
                    icon: GruhaIcons.bell,
                    circle: true,
                    size: 38,
                    iconSize: 18,
                    badgeCount: unreadCount,
                    onPressed: () => NotificationsSheet.show(context),
                    semanticLabel: 'Notifications',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Clean Search Pill + Filter Button ──────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: GruhaSurface(
                      onTap: () {
                        Haptics.selection();
                        context.go('/search');
                      },
                      color: g.subtle,
                      borderRadius: GruhaRadius.lgAll,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          GruhaIcon(
                            GruhaIcons.search,
                            size: 17,
                            color: g.heading,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Search locality, project or BHK',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.gType.body.copyWith(
                                color: g.muted,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GruhaIconButton(
                    icon: GruhaIcons.sliders,
                    size: 48,
                    iconSize: 19,
                    badgeCount: filter.activeFilterCount,
                    semanticLabel: 'Filter properties',
                    onPressed: () => FilterModal.show(
                      context,
                      current: filter,
                      onApply: (next) =>
                          ref.read(homeFilterProvider.notifier).state = next,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ── Minimal Category Strip ─────────────────────────────────────
            SizedBox(
              height: 88,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _CategoryTab(
                    icon: GruhaIcons.home,
                    label: 'Buy',
                    onTap: () => _openCategory('Buy'),
                  ),
                  _CategoryTab(
                    icon: GruhaIcons.key,
                    label: 'Rent',
                    onTap: () => _openCategory('Rent'),
                  ),
                  _CategoryTab(
                    icon: GruhaIcons.map,
                    label: 'Plots',
                    onTap: () => _openCategory('Plots'),
                  ),
                  _CategoryTab(
                    icon: GruhaIcons.building,
                    label: 'Commercial',
                    onTap: () => _openCategory('Commercial'),
                  ),
                  _CategoryTab(
                    icon: GruhaIcons.users,
                    label: 'PG',
                    onTap: () => _openCategory('PG'),
                  ),
                  _CategoryTab(
                    icon: GruhaIcons.buildings,
                    label: 'Projects',
                    onTap: () => context.push('/projects'),
                  ),
                ],
              ),
            ),

            // ── Exclusive Deals (only when backend returns deals) ──────────
            homeFeedAsync.maybeWhen(
              data: (feed) => feed.deals.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: GruhaSectionHeader(
                              title: 'Exclusive Deals',
                              actionLabel: 'See all',
                              onAction: () {
                                ref.read(propertyFilterProvider.notifier).state =
                                    PropertyFilterCriteria(
                                  city: city,
                                  dealsOnly: true,
                                );
                                context.go('/search');
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var i = 0; i < feed.deals.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 12),
                                  _CompactHighlightCard(
                                    property: feed.deals[i],
                                    isDealCard: true,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
              orElse: () => const SizedBox.shrink(),
            ),

            // ── Locality Quick Filter + Main Feed ──────────────────────────
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GruhaSectionHeader(
                title: 'Homes in $city',
                actionLabel: 'See all',
                onAction: () {
                  ref.read(propertyFilterProvider.notifier).state =
                      PropertyFilterCriteria(city: city);
                  context.go('/search');
                },
              ),
            ),
            if (corridors.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    GruhaChip(
                      label: 'All',
                      selected: selectedCorridor == 'All',
                      onTap: () {
                        ref.read(selectedCorridorProvider.notifier).state = 'All';
                        ref.read(homeFilterProvider.notifier).state =
                            filter.copyWith(clearLocality: true, page: 1);
                      },
                    ),
                    for (final c in corridors.take(10)) ...[
                      const SizedBox(width: 8),
                      GruhaChip(
                        label: c,
                        selected: selectedCorridor == c,
                        onTap: () {
                          ref.read(selectedCorridorProvider.notifier).state = c;
                          ref.read(homeFilterProvider.notifier).state =
                              filter.copyWith(locality: c, page: 1);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: homePropsAsync.when(
                loading: () => const Column(
                  children: [
                    GruhaPropertyCardShimmer(),
                    GruhaPropertyCardShimmer(),
                  ],
                ),
                error: (_, __) => GruhaErrorView(
                  message: 'Could not load listings in $city.',
                  onRetry: () => ref.invalidate(homePropertiesPageProvider),
                ),
                data: (page) => page.items.isEmpty
                    ? GruhaEmptyState(
                        icon: GruhaIcons.home,
                        title: 'No listings here yet',
                        message: 'Try another locality or clear filters.',
                        actionLabel: 'Reset',
                        onAction: () {
                          ref.read(selectedCorridorProvider.notifier).state =
                              'All';
                          ref.read(homeFilterProvider.notifier).state =
                              const PropertyFilterCriteria();
                        },
                      )
                    : Column(
                        children: [
                          for (final p in page.items) ...[
                            PropertyCard(property: p),
                            const SizedBox(height: 16),
                          ],
                          if (page.hasMore)
                            GruhaButton(
                              label: 'View all ${page.total} properties',
                              variant: GruhaButtonVariant.outline,
                              onPressed: () {
                                ref.read(propertyFilterProvider.notifier).state =
                                    filter.copyWith(city: city);
                                context.go('/search');
                              },
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Calm, clean icon-over-label category button (no heavy card boxes).
class _CategoryTab extends StatelessWidget {
  final GruhaIcons icon;
  final String label;
  final VoidCallback onTap;

  const _CategoryTab({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Haptics.selection();
          onTap();
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: g.subtle,
                borderRadius: GruhaRadius.xlAll,
              ),
              child: GruhaIcon(icon, size: 22, color: g.heading),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: context.gType.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: g.heading,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Calm horizontal highlight card: photo + 1 badge + price + title + locality.
class _CompactHighlightCard extends StatelessWidget {
  final PropertyEntity property;
  final bool isDealCard;

  const _CompactHighlightCard({
    required this.property,
    this.isDealCard = false,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final hasDeal = property.isDeal &&
        property.dealPrice != null &&
        property.dealPrice! > 0 &&
        property.dealPrice! < property.price;

    return SizedBox(
      width: 214,
      child: GruhaCard(
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        onTap: () => context.push('/properties/${property.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 122,
                  width: double.infinity,
                  child: CachedNetworkImage(
                    imageUrl: property.coverImageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const GruhaShimmer(
                      height: 122,
                      borderRadius: BorderRadius.zero,
                    ),
                    errorWidget: (_, __, ___) => ColoredBox(
                      color: g.subtle,
                      child: Center(
                        child: GruhaIcon(
                          GruhaIcons.home,
                          size: 24,
                          color: g.muted,
                        ),
                      ),
                    ),
                  ),
                ),
                if (isDealCard || hasDeal)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: GruhaBadge(
                      label: (property.dealTag?.isNotEmpty ?? false)
                          ? property.dealTag!
                          : 'DEAL',
                      tone: GruhaBadgeTone.gold,
                      solid: true,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        CurrencyFormatter.formatCompact(property.effectivePrice),
                        style: context.gType.h3,
                      ),
                      if (hasDeal) ...[
                        const SizedBox(width: 6),
                        Text(
                          CurrencyFormatter.formatCompact(property.price),
                          style: context.gType.caption.copyWith(
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    property.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.gType.label.copyWith(fontSize: 12.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${property.locality}, ${property.city}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.gType.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
