import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/property_entity.dart';
import '../providers/favorites_provider.dart';

/// Fixed comparison screen using `POST /v1/properties/batch` (`comparePropertiesProvider`)
/// instead of page-1 filtered list, using `effectivePrice`, handling plots/commercial
/// (no `0 BHK`), proper tie handling, full web matrix rows, and saved suggestions!
class PropertyComparisonScreen extends ConsumerWidget {
  const PropertyComparisonScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = context.gruha;
    final compareIds = ref.watch(compareSetProvider);
    final compareAsync = ref.watch(comparePropertiesProvider);
    final savedAsync = ref.watch(savedPropertiesProvider);

    return GruhaScaffold(
      topBar: GruhaTopBar(
        title: 'Compare Properties',
        subtitle: '${compareIds.length} of ${CompareSetNotifier.maxCompare} selected',
        actions: [
          if (compareIds.isNotEmpty)
            GruhaButton(
              label: 'Clear',
              variant: GruhaButtonVariant.ghost,
              size: GruhaButtonSize.sm,
              expand: false,
              onPressed: () => ref.read(compareSetProvider.notifier).clear(),
            ),
        ],
      ),
      body: compareIds.isEmpty
          ? _EmptyWithSuggestions(savedAsync: savedAsync)
          : compareAsync.when(
              loading: () => const GruhaLoadingView(message: 'Loading comparison…'),
              error: (_, __) => GruhaErrorView(
                message: 'Could not load selected properties for comparison.',
                onRetry: () => ref.invalidate(comparePropertiesProvider),
              ),
              data: (props) {
                if (props.isEmpty) {
                  return _EmptyWithSuggestions(savedAsync: savedAsync);
                }

                // Best-value index strictly when unique highest aiMatch > 0
                final maxMatch = props.map((p) => p.aiMatch).reduce((a, b) => a > b ? a : b);
                final bestCount = props.where((p) => p.aiMatch == maxMatch && maxMatch > 0).length;
                final bestId = bestCount == 1
                    ? props.firstWhere((p) => p.aiMatch == maxMatch).id
                    : null;

                final suggestions = (savedAsync.valueOrNull ?? const <PropertyEntity>[])
                    .where((p) => !compareIds.contains(p.id))
                    .take(3)
                    .toList();

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const SizedBox(width: 112),
                                for (final p in props)
                                  Container(
                                    width: 158,
                                    margin: const EdgeInsets.only(right: 10),
                                    child: GruhaCard(
                                      padding: const EdgeInsets.all(8),
                                      border: p.id == bestId
                                          ? Border.all(color: AppColors.gold500, width: 1.5)
                                          : Border.all(color: g.border),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Stack(
                                            children: [
                                              ClipRRect(
                                                borderRadius: GruhaRadius.mdAll,
                                                child: SizedBox(
                                                  height: 82,
                                                  width: double.infinity,
                                                  child: CachedNetworkImage(
                                                    imageUrl: p.coverImageUrl,
                                                    fit: BoxFit.cover,
                                                    errorWidget: (_, __, ___) =>
                                                        ColoredBox(color: g.subtle),
                                                  ),
                                                ),
                                              ),
                                              Positioned(
                                                top: 4,
                                                right: 4,
                                                child: GruhaIconButton(
                                                  icon: GruhaIcons.close,
                                                  circle: true,
                                                  size: 24,
                                                  iconSize: 12,
                                                  backgroundColor: const Color(0xCC071E36),
                                                  color: const Color(0xFFFFFFFF),
                                                  onPressed: () => ref
                                                      .read(compareSetProvider.notifier)
                                                      .remove(p.id),
                                                ),
                                              ),
                                              if (p.id == bestId)
                                                const Positioned(
                                                  left: 4,
                                                  bottom: 4,
                                                  child: GruhaBadge(
                                                    label: 'BEST VALUE',
                                                    tone: GruhaBadgeTone.gold,
                                                    solid: true,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            p.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.gType.label,
                                          ),
                                          Text(
                                            CurrencyFormatter.formatCompact(p.effectivePrice),
                                            style: context.gType.bodyStrong.copyWith(
                                              color: AppColors.gold600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _MatrixRow('Price', props.map((p) => CurrencyFormatter.formatCompact(p.effectivePrice)).toList()),
                            _MatrixRow('Rate / sq.ft', props.map((p) => p.pricePerSqFt > 0 ? CurrencyFormatter.formatRatePerSqFt(p.pricePerSqFt) : '—').toList()),
                            _MatrixRow('AI / Trust', props.map((p) => p.aiMatch > 0 ? '${p.aiMatch}%' : (p.verified ? 'Verified' : 'Pending')).toList()),
                            _MatrixRow('Location', props.map((p) => '${p.locality}, ${p.city}').toList()),
                            _MatrixRow('Super Area', props.map((p) => p.superBuiltUpArea > 0 ? '${p.superBuiltUpArea.round()} sq.ft' : '—').toList()),
                            _MatrixRow('Carpet Area', props.map((p) => p.carpetArea > 0 ? '${p.carpetArea.round()} sq.ft' : '—').toList()),
                            _MatrixRow('Layout', props.map((p) => p.bhk > 0 ? '${p.bhk} BHK' : p.propertyType).toList()),
                            _MatrixRow('Bathrooms', props.map((p) => p.bathrooms != null ? '${p.bathrooms}' : '—').toList()),
                            _MatrixRow('Balconies', props.map((p) => p.balconies != null ? '${p.balconies}' : '—').toList()),
                            _MatrixRow('Floor', props.map((p) => p.formattedFloor).toList()),
                            _MatrixRow('Furnishing', props.map((p) => p.furnishing ?? '—').toList()),
                            _MatrixRow('Facing', props.map((p) => p.facing).toList()),
                            _MatrixRow('Possession', props.map((p) => p.possessionStatus).toList()),
                            _MatrixRow('Gated', props.map((p) => p.gatedSecurity == true ? 'Yes' : (p.gatedSecurity == false ? 'No' : '—')).toList()),
                            _MatrixRow('Maintenance', props.map((p) => p.maintenanceFee != null && p.maintenanceFee! > 0 ? CurrencyFormatter.formatFull(p.maintenanceFee!) : '—').toList()),
                            _MatrixRow('Amenities', props.map((p) => p.amenities.isEmpty ? '—' : p.amenities.take(3).join(', ')).toList()),
                          ],
                        ),
                      ),
                      if (suggestions.isNotEmpty && compareIds.length < CompareSetNotifier.maxCompare) ...[
                        const SizedBox(height: 22),
                        Text('Add from Saved Homes', style: context.gType.h3),
                        const SizedBox(height: 10),
                        for (final s in suggestions) ...[
                          GruhaCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.gType.title),
                                      Text(
                                        '${CurrencyFormatter.formatCompact(s.effectivePrice)} · ${s.bhk > 0 ? "${s.bhk} BHK" : s.propertyType}',
                                        style: context.gType.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                GruhaButton(
                                  label: 'Add',
                                  size: GruhaButtonSize.sm,
                                  expand: false,
                                  icon: GruhaIcons.plus,
                                  onPressed: () => ref.read(compareSetProvider.notifier).toggle(s.id),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _MatrixRow extends StatelessWidget {
  final String label;
  final List<String> values;
  const _MatrixRow(this.label, this.values);

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: g.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: context.gType.caption.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          for (final v in values)
            Container(
              width: 158,
              margin: const EdgeInsets.only(right: 10),
              child: Text(
                v,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.gType.body.copyWith(fontSize: 12.5, color: g.heading),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyWithSuggestions extends ConsumerWidget {
  final AsyncValue<List<PropertyEntity>> savedAsync;
  const _EmptyWithSuggestions({required this.savedAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = savedAsync.valueOrNull ?? const <PropertyEntity>[];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GruhaEmptyState(
          icon: GruhaIcons.scale,
          title: 'Compare up to 3 properties',
          message:
              'Tap Compare on any property card or pick from your saved homes below.',
          actionLabel: 'Browse Homes',
          onAction: () => context.go('/search'),
        ),
        if (saved.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Your Saved Properties', style: context.gType.h3),
          const SizedBox(height: 10),
          for (final p in saved) ...[
            GruhaCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.gType.title),
                        Text(
                          '${CurrencyFormatter.formatCompact(p.effectivePrice)} · ${p.bhk > 0 ? "${p.bhk} BHK" : p.propertyType}',
                          style: context.gType.caption,
                        ),
                      ],
                    ),
                  ),
                  GruhaButton(
                    label: 'Compare',
                    size: GruhaButtonSize.sm,
                    expand: false,
                    onPressed: () => ref.read(compareSetProvider.notifier).toggle(p.id),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}
