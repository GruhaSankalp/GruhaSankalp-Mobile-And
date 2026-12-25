import 'dart:async';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/main_scaffold_nav.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../engagement/data/engagement_service.dart';
import '../../domain/entities/property_entity.dart';
import '../../domain/repositories/property_repository.dart';
import '../providers/favorites_provider.dart';
import '../providers/property_provider.dart';
import '../widgets/filter_modal.dart';
import '../widgets/property_card.dart';

/// Complete Search screen matching web `SearchPageClient.tsx`:
/// Debounced keyword search · Category tabs · Active removable chips ·
/// Sort bar · Grid/List vs **Interactive OSM Map View with Price Pills** ·
/// Save Search Alert (`POST /v1/alerts`) · Share Link · Pagination!
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  bool _mapMode = false;
  PropertyEntity? _selectedPin;

  static const _categories = ['All', 'Buy', 'Rent', 'Commercial', 'Plots', 'PG'];
  static const _sorts = [
    ('recommended', 'Recommended'),
    ('newest', 'Newest'),
    ('price-low', 'Low Price'),
    ('price-high', 'High Price'),
    ('area', 'Area'),
  ];

  @override
  void initState() {
    super.initState();
    TabScrollRegistry.register(1, _scrollCtrl);
    final initialQ = ref.read(propertyFilterProvider).query ?? '';
    _searchCtrl.text = initialQ;
  }

  @override
  void dispose() {
    TabScrollRegistry.unregister(1, _scrollCtrl);
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final q = value.trim();
      final curr = ref.read(propertyFilterProvider);
      ref.read(propertyFilterProvider.notifier).state = curr.copyWith(
        query: q.isEmpty ? null : q,
        clearQuery: q.isEmpty,
        page: 1,
      );
      if (q.length >= 2) {
        ref.read(recentSearchesProvider.notifier).push(q);
      }
    });
  }

  Future<void> _saveAlert() async {
    final authed = ref.read(authNotifierProvider).isAuthenticated;
    if (!authed) {
      context.showToast('Sign in to save a search alert', isWarning: true);
      context.push('/login');
      return;
    }
    final f = ref.read(propertyFilterProvider);
    try {
      await ref.read(engagementServiceProvider).createAlert(
            city: f.city ?? 'Hyderabad',
            locality: f.locality,
            category: f.category ?? 'Buy',
            bhk: f.bedrooms?.toString(),
            maxBudget: f.maxPrice?.toString(),
          );
      ref.invalidate(myAlertsProvider);
      if (mounted) {
        context.showToast('Search alert saved!', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        context.showToast(
          e is AppException ? e.message : 'Could not save alert.',
          isError: true,
        );
      }
    }
  }

  void _shareSearch() {
    final f = ref.read(propertyFilterProvider);
    final params = <String, String>{
      if (f.city != null && f.city!.isNotEmpty) 'city': f.city!,
      if (f.locality != null && f.locality!.isNotEmpty) 'locality': f.locality!,
      if (f.category != null && f.category!.isNotEmpty) 'category': f.category!,
      if (f.query != null && f.query!.isNotEmpty) 'q': f.query!,
      if (f.bedrooms != null) 'bhk': '${f.bedrooms}',
    };
    final path = switch (f.category) {
      'Rent' => '/rent',
      'PG' => '/pg',
      'Plots' => '/plots',
      'Commercial' => '/commercial',
      _ => '/buy',
    };
    final uri = Uri(path: path, queryParameters: params.isEmpty ? null : params);
    Clipboard.setData(ClipboardData(text: 'https://gruhasankalp.com$uri'));
    context.showToast('Search link copied!', isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final filter = ref.watch(propertyFilterProvider);
    final pageAsync = ref.watch(propertySearchPageProvider);
    final recents = ref.watch(recentSearchesProvider);
    final topPad = MediaQuery.paddingOf(context).top;

    return GruhaScaffold(
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 10),
            color: g.surface,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GruhaTextField(
                        controller: _searchCtrl,
                        hint: 'Locality, project, builder…',
                        prefixIcon: GruhaIcons.search,
                        textInputAction: TextInputAction.search,
                        onChanged: _onQueryChanged,
                        onSubmitted: _onQueryChanged,
                        suffix: _searchCtrl.text.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  _searchCtrl.clear();
                                  _onQueryChanged('');
                                },
                                child: GruhaIcon(
                                  GruhaIcons.close,
                                  size: 15,
                                  color: g.muted,
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GruhaIconButton(
                      icon: GruhaIcons.sliders,
                      size: 42,
                      iconSize: 18,
                      badgeCount: filter.activeFilterCount,
                      onPressed: () => FilterModal.show(
                        context,
                        current: filter,
                        onApply: (next) =>
                            ref.read(propertyFilterProvider.notifier).state = next,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 7),
                    itemBuilder: (_, i) {
                      final c = _categories[i];
                      final active = (c == 'All' && (filter.category == null || filter.category!.isEmpty)) ||
                          filter.category == c;
                      return GruhaChip(
                        label: c,
                        selected: active,
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        onTap: () {
                          ref.read(propertyFilterProvider.notifier).state =
                              c == 'All'
                                  ? filter.copyWith(clearCategory: true, clearPurpose: true, page: 1)
                                  : filter.copyWith(
                                      category: c,
                                      purpose: (c == 'Rent' || c == 'PG')
                                          ? 'Rent'
                                          : (c == 'Buy' || c == 'Plots' ? 'Buy' : null),
                                      clearPurpose: c == 'Commercial',
                                      page: 1,
                                    );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    GruhaChip(
                      label: _mapMode ? 'List' : 'Map',
                      icon: _mapMode ? GruhaIcons.list : GruhaIcons.map,
                      selected: _mapMode,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      onTap: () => setState(() {
                        _mapMode = !_mapMode;
                        _selectedPin = null;
                      }),
                    ),
                    const SizedBox(width: 6),
                    GruhaChip(
                      label: 'Alert',
                      icon: GruhaIcons.bell,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      onTap: _saveAlert,
                    ),
                    const SizedBox(width: 6),
                    GruhaChip(
                      label: 'Share',
                      icon: GruhaIcons.share,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      onTap: _shareSearch,
                    ),
                    const Spacer(),
                    GruhaSurface(
                      onTap: () async {
                        final picked = await showGruhaSheet<String>(
                          context,
                          builder: (_) => Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Sort Results', style: context.gType.h2),
                                const SizedBox(height: 8),
                                for (final s in _sorts)
                                  GruhaListRow(
                                    title: s.$2,
                                    trailing: (filter.sort ?? 'recommended') == s.$1
                                        ? const GruhaIcon(
                                            GruhaIcons.checkCircle,
                                            size: 17,
                                            color: AppColors.steel,
                                          )
                                        : null,
                                    onTap: () => Navigator.of(context).pop(s.$1),
                                  ),
                              ],
                            ),
                          ),
                        );
                        if (picked != null) {
                          ref.read(propertyFilterProvider.notifier).state =
                              filter.copyWith(sort: picked, page: 1);
                        }
                      },
                      color: g.subtle,
                      border: Border.all(color: g.border),
                      borderRadius: GruhaRadius.pillAll,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GruhaIcon(GruhaIcons.sort, size: 12.5, color: g.heading),
                          const SizedBox(width: 4),
                          Text('Sort', style: context.gType.caption.copyWith(fontWeight: FontWeight.w600, color: g.heading)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const GruhaDivider(),
          Expanded(
            child: pageAsync.when(
              loading: () => ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  GruhaPropertyCardShimmer(),
                  GruhaPropertyCardShimmer(),
                ],
              ),
              error: (_, __) => GruhaErrorView(
                message: 'Could not search properties right now.',
                onRetry: () => ref.invalidate(propertySearchPageProvider),
              ),
              data: (page) {
                if (_mapMode) {
                  return _SearchMapView(
                    items: page.items,
                    selected: _selectedPin,
                    onSelect: (p) => setState(() => _selectedPin = p),
                  );
                }

                return GruhaPullToRefresh(
                  onRefresh: () async {
                    ref.invalidate(propertySearchPageProvider);
                    await ref.read(propertySearchPageProvider.future);
                  },
                  child: ListView(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                    children: [
                      if (!filter.hasAnyFilter && recents.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Recent Searches', style: context.gType.label),
                            GestureDetector(
                              onTap: () => ref.read(recentSearchesProvider.notifier).clear(),
                              child: Text('Clear', style: context.gType.caption.copyWith(color: AppColors.steel)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: recents
                              .map((q) => GruhaChip(
                                    label: q,
                                    icon: GruhaIcons.clock,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    onTap: () {
                                      _searchCtrl.text = q;
                                      _onQueryChanged(q);
                                    },
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 12),
                      ],
                      // Active removable filter chips
                      if (filter.activeFilterCount > 0) ...[
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (filter.city != null)
                              GruhaChip(
                                label: filter.city!,
                                trailingIcon: GruhaIcons.close,
                                onTap: () => ref.read(propertyFilterProvider.notifier).state =
                                    filter.copyWith(clearCity: true, clearLocality: true, page: 1),
                              ),
                            if (filter.locality != null)
                              GruhaChip(
                                label: filter.locality!,
                                trailingIcon: GruhaIcons.close,
                                onTap: () => ref.read(propertyFilterProvider.notifier).state =
                                    filter.copyWith(clearLocality: true, page: 1),
                              ),
                            if (filter.propertyType != null)
                              GruhaChip(
                                label: filter.propertyType!,
                                trailingIcon: GruhaIcons.close,
                                onTap: () => ref.read(propertyFilterProvider.notifier).state =
                                    filter.copyWith(clearPropertyType: true, page: 1),
                              ),
                            if (filter.verifiedOnly == true)
                              GruhaChip(
                                label: 'Verified Only',
                                trailingIcon: GruhaIcons.close,
                                onTap: () => ref.read(propertyFilterProvider.notifier).state =
                                    filter.copyWith(clearVerifiedOnly: true, page: 1),
                              ),
                            if (filter.dealsOnly == true)
                              GruhaChip(
                                label: 'Deals Only',
                                trailingIcon: GruhaIcons.close,
                                onTap: () => ref.read(propertyFilterProvider.notifier).state =
                                    filter.copyWith(clearDealsOnly: true, page: 1),
                              ),
                            GruhaChip(
                              label: 'Clear all',
                              selected: true,
                              onTap: () {
                                _searchCtrl.clear();
                                ref.read(propertyFilterProvider.notifier).state =
                                    const PropertyFilterCriteria();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      Text(
                        '${page.total} ${page.total == 1 ? "property" : "properties"} found',
                        style: context.gType.caption.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      if (page.items.isEmpty)
                        GruhaEmptyState(
                          icon: GruhaIcons.search,
                          title: 'No matching listings',
                          message: 'Try broadening your filters or searching another locality.',
                          actionLabel: 'Clear Filters',
                          onAction: () {
                            _searchCtrl.clear();
                            ref.read(propertyFilterProvider.notifier).state =
                                const PropertyFilterCriteria();
                          },
                        )
                      else ...[
                        for (final p in page.items) ...[
                          PropertyCard(property: p),
                          const SizedBox(height: 14),
                        ],
                        if (page.totalPages > 1)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GruhaButton(
                                label: 'Prev',
                                variant: GruhaButtonVariant.outline,
                                size: GruhaButtonSize.sm,
                                expand: false,
                                icon: GruhaIcons.chevronLeft,
                                onPressed: page.page > 1
                                    ? () {
                                        ref.read(propertyFilterProvider.notifier).state =
                                            filter.copyWith(page: page.page - 1);
                                        _scrollCtrl.animateTo(
                                          0,
                                          duration: const Duration(milliseconds: 260),
                                          curve: Curves.easeOut,
                                        );
                                      }
                                    : null,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: Text(
                                  'Page ${page.page} of ${page.totalPages}',
                                  style: context.gType.label,
                                ),
                              ),
                              GruhaButton(
                                label: 'Next',
                                variant: GruhaButtonVariant.outline,
                                size: GruhaButtonSize.sm,
                                expand: false,
                                trailingIcon: GruhaIcons.chevronRight,
                                onPressed: page.hasMore
                                    ? () {
                                        ref.read(propertyFilterProvider.notifier).state =
                                            filter.copyWith(page: page.page + 1);
                                        _scrollCtrl.animateTo(
                                          0,
                                          duration: const Duration(milliseconds: 260),
                                          curve: Curves.easeOut,
                                        );
                                      }
                                    : null,
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive OSM search map with custom navy/gold price pills matching web `.map-price-pill`.
class _SearchMapView extends StatelessWidget {
  final List<PropertyEntity> items;
  final PropertyEntity? selected;
  final ValueChanged<PropertyEntity> onSelect;

  const _SearchMapView({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  static const int _zoom = 12;
  static const double _tileSize = 256;

  double _latToWorldY(double lat) {
    final rad = lat.clamp(-85.0, 85.0) * math.pi / 180.0;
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

  List<List<PropertyEntity>> _groupPins(List<PropertyEntity> items) {
    final groups = <List<PropertyEntity>>[];
    for (final p in items) {
      final x = _lngToWorldX(p.longitude), y = _latToWorldY(p.latitude);
      final near = groups.where((g) =>
          (x - _lngToWorldX(g.first.longitude)).abs() < 78 &&
          (y - _latToWorldY(g.first.latitude)).abs() < 34);
      if (near.isEmpty) {
        groups.add([p]);
      } else {
        near.first.add(p);
      }
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final pinned = items.where((p) => p.hasValidCoordinates).toList();
    if (pinned.isEmpty) {
      return const GruhaEmptyState(
        icon: GruhaIcons.map,
        title: 'No pinned coordinates',
        message:
            'None of the matching listings have exact GPS coordinates yet. Switch back to List view to browse all results.',
      );
    }

    final centerLat =
        pinned.map((e) => e.latitude).reduce((a, b) => a + b) / pinned.length;
    final centerLng =
        pinned.map((e) => e.longitude).reduce((a, b) => a + b) / pinned.length;
    final cwx = _lngToWorldX(centerLng);
    final cwy = _latToWorldY(centerLat);
    final ctxTile = (cwx / _tileSize).floor();
    final ctyTile = (cwy / _tileSize).floor();
    final fx = cwx - ctxTile * _tileSize;
    final fy = cwy - ctyTile * _tileSize;

    final preview = selected ?? pinned.first;

    return Stack(
      children: [
        LayoutBuilder(
          builder: (_, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            return Stack(
              children: [
                for (var dx = -2; dx <= 2; dx++)
                  for (var dy = -2; dy <= 2; dy++)
                    Positioned(
                      left: w / 2 - fx + dx * _tileSize,
                      top: h / 2 - fy + dy * _tileSize,
                      width: _tileSize,
                      height: _tileSize,
                      child: CachedNetworkImage(
                        imageUrl:
                            'https://tile.openstreetmap.org/$_zoom/${ctxTile + dx}/${ctyTile + dy}.png',
                        httpHeaders: const {
                          'User-Agent': 'GruhaSankalpMobile/1.0',
                        },
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) =>
                            ColoredBox(color: g.subtle),
                      ),
                    ),
                for (final group in _groupPins(pinned))
                  Positioned(
                    left: w / 2 + (_lngToWorldX(group.first.longitude) - cwx) - 36,
                    top: h / 2 + (_latToWorldY(group.first.latitude) - cwy) - 16,
                    child: _MapPin(
                      label: group.length > 1
                          ? '${group.length} homes'
                          : CurrencyFormatter.formatCompact(group.first.effectivePrice),
                      selected: group.any((p) => p.id == preview.id),
                      // Tapping a group steps through the homes inside it.
                      onTap: () {
                        Haptics.selection();
                        final at = group.indexWhere((p) => p.id == preview.id);
                        onSelect(group[(at + 1) % group.length]);
                      },
                    ),
                  ),
              ],
            );
          },
        ),
        Positioned(
          left: 14,
          right: 14,
          bottom: 94 + MediaQuery.paddingOf(context).bottom,
          child: GruhaCard(
            elevated: true,
            padding: const EdgeInsets.all(10),
            onTap: () => context.push('/properties/${preview.id}'),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: GruhaRadius.mdAll,
                  child: SizedBox(
                    width: 72,
                    height: 64,
                    child: CachedNetworkImage(
                      imageUrl: preview.coverImageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => ColoredBox(color: g.subtle),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        CurrencyFormatter.formatCompact(preview.effectivePrice),
                        style: context.gType.h3,
                      ),
                      Text(
                        preview.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.gType.label,
                      ),
                      Text(
                        '${preview.locality}, ${preview.city}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.gType.caption,
                      ),
                    ],
                  ),
                ),
                GruhaIcon(GruhaIcons.chevronRight, size: 17, color: g.muted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MapPin extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MapPin({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy900 : const Color(0xFFFFFFFF),
            borderRadius: GruhaRadius.pillAll,
            border: Border.all(color: AppColors.navy900),
            boxShadow: GruhaShadows.cardLight,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: GruhaType.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? const Color(0xFFFFFFFF) : AppColors.navy900,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
