import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/main_scaffold_nav.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../engagement/data/engagement_service.dart';
import '../providers/favorites_provider.dart';
import '../widgets/property_card.dart';

/// Saved Properties + Search Alerts screen matching web `/saved`.
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  final _scrollCtrl = ScrollController();
  int _tabIdx = 0;

  @override
  void initState() {
    super.initState();
    TabScrollRegistry.register(2, _scrollCtrl);
  }

  @override
  void dispose() {
    TabScrollRegistry.unregister(2, _scrollCtrl);
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final favIds = ref.watch(favoritesProvider);
    final savedAsync = ref.watch(savedPropertiesProvider);
    final authed = ref.watch(authNotifierProvider.select((a) => a.isAuthenticated));
    final compareCount = ref.watch(compareSetProvider.select((s) => s.length));
    final topPad = MediaQuery.paddingOf(context).top;

    return GruhaScaffold(
      floatingAction: _tabIdx == 0 && compareCount >= 2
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
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(16, topPad + 12, 16, 12),
            color: g.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Saved', style: context.gType.h1),
                          Text(
                            '${favIds.length} shortlisted ${favIds.length == 1 ? "property" : "properties"}',
                            style: context.gType.caption,
                          ),
                        ],
                      ),
                    ),
                    if (_tabIdx == 0 && favIds.isNotEmpty)
                      GruhaButton(
                        label: 'Clear All',
                        variant: GruhaButtonVariant.ghost,
                        size: GruhaButtonSize.sm,
                        expand: false,
                        onPressed: () async {
                          final ok = await showGruhaConfirm(
                            context,
                            title: 'Clear Saved Homes?',
                            message:
                                'Remove all shortlisted properties from this device and your account?',
                            confirmLabel: 'Clear All',
                            destructive: true,
                          );
                          if (!ok) return;
                          await ref.read(favoritesProvider.notifier).clear();
                          if (context.mounted) {
                            context.showToast('Saved list cleared', isSuccess: true);
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                GruhaSegmentedTabs(
                  tabs: const ['Saved Properties', 'Search Alerts'],
                  activeIndex: _tabIdx,
                  onChanged: (i) => setState(() => _tabIdx = i),
                ),
              ],
            ),
          ),
          const GruhaDivider(),
          Expanded(
            child: _tabIdx == 0
                ? savedAsync.when(
                    loading: () => ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [GruhaPropertyCardShimmer()],
                    ),
                    error: (_, __) => GruhaErrorView(
                      message: 'Could not load your saved properties.',
                      onRetry: () => ref.invalidate(savedPropertiesProvider),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return GruhaEmptyState(
                          icon: GruhaIcons.heart,
                          title: 'No saved homes yet',
                          message:
                              'Tap the heart icon on any listing to shortlist and compare it later.',
                          actionLabel: 'Explore Homes',
                          onAction: () => context.go('/search'),
                        );
                      }
                      return GruhaPullToRefresh(
                        onRefresh: () async {
                          await ref
                              .read(favoritesProvider.notifier)
                              .syncWithServer();
                          ref.invalidate(savedPropertiesProvider);
                          await ref.read(savedPropertiesProvider.future);
                        },
                        child: ListView.separated(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 14),
                          itemBuilder: (_, i) => PropertyCard(property: items[i]),
                        ),
                      );
                    },
                  )
                : !authed
                    ? GruhaEmptyState(
                        icon: GruhaIcons.bell,
                        title: 'Sign in for alerts',
                        message:
                            'Save custom locality & budget alerts to track matching properties.',
                        actionLabel: 'Sign In',
                        onAction: () => context.push('/login'),
                      )
                    : ref.watch(myAlertsProvider).when(
                          loading: () => const GruhaLoadingView(message: 'Loading alerts…'),
                          error: (_, __) => GruhaErrorView(
                            message: 'Could not load search alerts.',
                            onRetry: () => ref.invalidate(myAlertsProvider),
                          ),
                          data: (alerts) => alerts.isEmpty
                              ? GruhaEmptyState(
                                  icon: GruhaIcons.bell,
                                  title: 'No alerts saved',
                                  message: 'Use the Alert button on Search or Activity Dashboard.',
                                  actionLabel: 'Go to Search',
                                  onAction: () => context.go('/search'),
                                )
                              : ListView.separated(
                                  controller: _scrollCtrl,
                                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                                  itemCount: alerts.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                                  itemBuilder: (_, i) {
                                    final a = alerts[i];
                                    return GruhaCard(
                                      child: Row(
                                        children: [
                                          const GruhaIcon(GruhaIcons.bell, size: 17, color: AppColors.gold600),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${a.category} · ${(a.locality?.isNotEmpty ?? false) ? "${a.locality}, " : ""}${a.city}',
                                                  style: context.gType.title,
                                                ),
                                                if (a.bhk != null)
                                                  Text('${a.bhk} BHK', style: context.gType.caption),
                                              ],
                                            ),
                                          ),
                                          GruhaIconButton(
                                            icon: GruhaIcons.trash,
                                            size: 34,
                                            iconSize: 15,
                                            color: g.danger,
                                            onPressed: () async {
                                              try {
                                                await ref.read(engagementServiceProvider).deleteAlert(a.id);
                                                ref.invalidate(myAlertsProvider);
                                              } catch (e) {
                                                if (context.mounted) {
                                                  context.showToast(
                                                    e is AppException ? e.message : 'Failed to remove alert',
                                                    isError: true,
                                                  );
                                                }
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
          ),
        ],
      ),
    );
  }
}
