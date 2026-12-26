import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/send_enquiry_modal.dart';
import '../../../properties/domain/repositories/property_repository.dart';
import '../../../properties/presentation/providers/property_provider.dart';
import '../../data/content_service.dart';

/// Sends an enquiry to the project's builder, about [unit] when one was picked.
void _contactBuilder(BuildContext context, ProjectItem p, {ProjectUnitItem? unit}) {
  final about = unit == null
      ? ''
      : ' (${unit.bedrooms} BHK, unit ${unit.unitNo}, tower ${unit.tower})';
  SendEnquiryModal.show(
    context,
    projectId: p.id,
    propertyTitle: p.name,
    initialMessage:
        'Hi, I am interested in ${p.name}$about. Please call me back with more details.',
  );
}

/// Builder Townships directory & interactive Floor-Stacking Unit Matrix.
/// Matches web `/projects` (`ProjectsClient.tsx`) and extends it with `/projects/{id}/matrix`.
class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  static const _cities = ['Hyderabad'];
  String _city = _cities.first;
  String _query = '';

  void _openMatrix(ProjectItem proj) {
    showGruhaSheet(
      context,
      maxHeightFactor: 0.88,
      builder: (_) => _ProjectMatrixSheet(project: proj),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final asyncProjects = ref.watch(projectsListProvider(_city));

    return GruhaScaffold(
      topBar: const GruhaTopBar(
        title: 'RERA Projects',
        subtitle: 'Verified builder townships & unit availability',
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            color: g.surface,
            child: Column(
              children: [
                GruhaTextField(
                  hint: 'Search project, builder, or locality…',
                  prefixIcon: GruhaIcons.search,
                  onChanged: (v) => setState(() => _query = v),
                ),
                if (_cities.length > 1) const SizedBox(height: 10),
                if (_cities.length > 1) SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _cities.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = _cities[i];
                      return GruhaChip(
                        label: c,
                        selected: _city == c,
                        onTap: () => setState(() => _city = c),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const GruhaDivider(),
          Expanded(
            child: asyncProjects.when(
              loading: () => const GruhaLoadingView(message: 'Loading projects…'),
              error: (_, __) => GruhaErrorView(
                message: 'Could not load builder projects.',
                onRetry: () => ref.invalidate(projectsListProvider(_city)),
              ),
              data: (all) {
                final q = _query.trim().toLowerCase();
                final items = q.isEmpty
                    ? all
                    : all
                        .where((p) =>
                            p.name.toLowerCase().contains(q) ||
                            p.builderName.toLowerCase().contains(q) ||
                            p.locality.toLowerCase().contains(q))
                        .toList();
                if (items.isEmpty) {
                  return const GruhaEmptyState(
                    icon: GruhaIcons.buildings,
                    title: 'No projects found',
                    message: 'Clear your search to see every project.',
                  );
                }

                return GruhaPullToRefresh(
                  onRefresh: () async {
                    ref.invalidate(projectsListProvider(_city));
                    await ref.read(projectsListProvider(_city).future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final p = items[i];
                      final availPct = p.totalUnits > 0
                          ? (p.availableUnits / p.totalUnits).clamp(0.0, 1.0)
                          : 0.0;
                      return GruhaCard(
                        elevated: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.name, style: context.gType.h3),
                                      const SizedBox(height: 2),
                                      Text(
                                        'by ${p.builderName}',
                                        style: context.gType.subtext.copyWith(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                GruhaBadge(
                                  label: p.status,
                                  tone: p.status.toLowerCase().contains('ready')
                                      ? GruhaBadgeTone.emerald
                                      : GruhaBadgeTone.gold,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
 spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GruhaIcon(GruhaIcons.mapPin,
                                        size: 13, color: g.muted),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        '${p.locality}, ${p.city}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.gType.subtext,
                                      ),
                                    ),
                                  ],
                                ),
                                if (p.reraId.isNotEmpty)
                                  GruhaBadge(
                                    label: 'RERA: ${p.reraId}',
                                    tone: GruhaBadgeTone.navy,
                                    icon: GruhaIcons.shieldCheck,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _MiniStat(label: 'Towers', value: '${p.totalTowers}'),
                                const SizedBox(width: 10),
                                _MiniStat(label: 'Total', value: '${p.totalUnits}'),
                                const SizedBox(width: 10),
                                _MiniStat(
                                  label: 'Available',
                                  value: '${p.availableUnits}',
                                  highlight: true,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('Starting from', style: context.gType.caption),
                                      Text(
                                        CurrencyFormatter.formatCompact(p.priceFrom),
                                        style: context.gType.h3.copyWith(
                                          color: g.isDark ? const Color(0xFFFFFFFF) : AppColors.navy950,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (p.totalUnits > 0) ...[
                              const SizedBox(height: 10),
                              GruhaLinearProgress(
                                value: 1 - availPct,
                                height: 5,
                                color: AppColors.steel,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${((1 - availPct) * 100).round()}% absorbed · ${p.availableUnits} units open',
                                style: context.gType.caption,
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: GruhaButton(
                                    label: 'Units',
                                    variant: GruhaButtonVariant.outline,
                                    size: GruhaButtonSize.sm,
                                    onPressed: () => _openMatrix(p),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GruhaButton(
                                    label: 'Listings',
                                    variant: GruhaButtonVariant.outline,
                                    size: GruhaButtonSize.sm,
                                    onPressed: () {
                                      ref.read(propertyFilterProvider.notifier).state =
                                          PropertyFilterCriteria(query: p.name, city: p.city);
                                      context.go('/search');
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            GruhaButton(
                              label: 'Contact Builder',
                              icon: GruhaIcons.send,
                              size: GruhaButtonSize.sm,
                              onPressed: () => _contactBuilder(context, p),
                            ),
                          ],
                        ),
                      );
                    },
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

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _MiniStat({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.gType.caption),
        Text(
          value,
          style: context.gType.bodyStrong.copyWith(
            color: highlight ? g.emerald : g.heading,
          ),
        ),
      ],
    );
  }
}

class _ProjectMatrixSheet extends ConsumerStatefulWidget {
  final ProjectItem project;
  const _ProjectMatrixSheet({required this.project});

  @override
  ConsumerState<_ProjectMatrixSheet> createState() =>
      _ProjectMatrixSheetState();
}

class _ProjectMatrixSheetState extends ConsumerState<_ProjectMatrixSheet> {
  late Future<ProjectMatrixData> _future;
  String? _selectedTower;

  @override
  void initState() {
    super.initState();
    _future = ref.read(contentServiceProvider).getProjectMatrix(widget.project.id);
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.project.name, style: context.gType.h2),
                    Text('Floor-stacking unit matrix', style: context.gType.caption),
                  ],
                ),
              ),
              GruhaIconButton(
                icon: GruhaIcons.close,
                size: 34,
                iconSize: 16,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Flexible(
            child: FutureBuilder<ProjectMatrixData>(
              future: _future,
              builder: (_, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: GruhaLoadingView(message: 'Loading unit matrix…'),
                  );
                }
                if (snap.hasError || !snap.hasData) {
                  return GruhaErrorView(
                    message: 'Unit matrix is not available for this project.',
                    onRetry: () => setState(() {
                      _future = ref
                          .read(contentServiceProvider)
                          .getProjectMatrix(widget.project.id);
                    }),
                  );
                }
                final m = snap.data!;
                final towers = m.units.map((u) => u.tower).toSet().toList()..sort();
                final activeTower = _selectedTower ?? (towers.isNotEmpty ? towers.first : '');
                final towerUnits = m.units.where((u) => u.tower == activeTower).toList()
                  ..sort((a, b) => b.floor.compareTo(a.floor));

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GruhaCard(
                        color: g.subtle,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Absorption', style: context.gType.label),
                                Text(
                                  '${m.pct.toStringAsFixed(0)}% Sold',
                                  style: context.gType.bodyStrong.copyWith(color: AppColors.steel),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            GruhaLinearProgress(
                              value: m.total > 0 ? m.sold / m.total : 0,
                              height: 7,
                              color: AppColors.steel,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Total: ${m.total}', style: context.gType.caption),
                                Text('Available: ${m.available}', style: context.gType.caption.copyWith(color: g.emerald)),
                                Text('Sold: ${m.sold}', style: context.gType.caption),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (towers.length > 1) ...[
                        const SizedBox(height: 12),
                        GruhaSegmentedTabs(
                          tabs: towers.map((t) => 'Tower $t').toList(),
                          activeIndex: towers.indexOf(activeTower).clamp(0, towers.length - 1),
                          scrollable: towers.length > 3,
                          onChanged: (idx) => setState(() => _selectedTower = towers[idx]),
                        ),
                      ],
                      const SizedBox(height: 12),
                      if (towerUnits.any((u) => u.status == 'Available')) ...[
                        Text(
                          'Tap an available unit to enquire about it.',
                          style: context.gType.caption,
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (towerUnits.isEmpty)
                        const GruhaEmptyState(
                          icon: GruhaIcons.layers,
                          title: 'No units uploaded yet',
                          message: 'Check back soon for unit inventory updates.',
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: towerUnits.map((u) {
                            final status = u.status.toLowerCase();
                            final (bg, fg) = status == 'available'
                                ? (g.emeraldSoft, g.emerald)
                                : status == 'hold' || status == 'blocked'
                                    ? (g.amberSoft, g.amber)
                                    : (g.subtle, g.muted);
                            final open = u.status == 'Available';
                            final tile = Container(
                              width: 102,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: GruhaRadius.mdAll,
                                border: Border.all(color: fg.withValues(alpha: 0.35)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${u.unitNo} · F${u.floor}',
                                    style: context.gType.caption.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${u.bedrooms} BHK · ${u.area.round()} sf',
                                    style: context.gType.caption.copyWith(fontSize: 9.5),
                                  ),
                                  Text(
                                    CurrencyFormatter.formatCompact(u.price),
                                    style: context.gType.label.copyWith(fontSize: 11),
                                  ),
                                  if (open)
                                    Text(
                                      'Enquire',
                                      style: context.gType.caption.copyWith(
                                        color: fg,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                            );
                            if (!open) return tile;
                            return Semantics(
                              button: true,
                              label: 'Enquire about unit ${u.unitNo}, tower ${u.tower}',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _contactBuilder(context, widget.project, unit: u),
                                child: tile,
                              ),
                            );
                          }).toList(),
                        ),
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

