import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/engagement_service.dart';
import '../../../properties/presentation/providers/property_provider.dart';

/// Unified Buyer & Lister Activity Dashboard matching web `/dashboard`.
/// Tabs: Visits (QR Gate Pass + status update) · Enquiries · Alerts (CRUD) · Recent
class DashboardScreen extends ConsumerStatefulWidget {
  final String initialTab; // visits | enquiries | alerts | recent
  const DashboardScreen({super.key, this.initialTab = 'visits'});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  static const _tabs = ['Visits', 'Enquiries', 'Alerts', 'Recent'];
  late int _tabIdx;

  @override
  void didUpdateWidget(DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabIdx = _indexOf(widget.initialTab);
    }
  }

  static int _indexOf(String tab) => switch (tab) {
        'enquiries' => 1,
        'alerts' => 2,
        'recent' => 3,
        _ => 0,
      };

  @override
  void initState() {
    super.initState();
    _tabIdx = _indexOf(widget.initialTab);
  }

  void _openGatePass(VisitItem v) {
    final pass = (v.gatePasscode?.isNotEmpty ?? false)
        ? v.gatePasscode!
        : 'GS-${v.id.substring(0, v.id.length.clamp(0, 6)).toUpperCase()}';
    showGruhaDialog(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Site Visit Gate Pass', style: ctx.gType.h2),
            const SizedBox(height: 4),
            Text(
              v.propertyTitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ctx.gType.subtext,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: GruhaRadius.xlAll,
                border: Border.all(color: ctx.gruha.border),
              ),
              child: QrImageView(
                data: 'GRUHASANKALP|VISIT:${v.id}|PASS:$pass',
                size: 168,
                backgroundColor: const Color(0xFFFFFFFF),
              ),
            ),
            const SizedBox(height: 10),
            Text(pass, style: ctx.gType.h1.copyWith(letterSpacing: 2.2)),
            Text('${v.date} · ${v.timeSlot}', style: ctx.gType.subtext),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GruhaButton(
                    label: 'Copy Code',
                    variant: GruhaButtonVariant.outline,
                    icon: GruhaIcons.copy,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: pass));
                      ctx.showToast('Passcode copied', isSuccess: true);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GruhaButton(
                    label: 'Close',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCreateAlert() async {
    final cities = await ref.read(citiesProvider.future);
    if (!mounted) return;
    await showGruhaSheet(
      context,
      builder: (_) => _CreateAlertSheet(cities: cities),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final auth = ref.watch(authNotifierProvider);

    return GruhaScaffold(
      topBar: GruhaTopBar(
        title: 'Activity Dashboard',
        subtitle: auth.user?.fullName ?? 'Visits, enquiries, alerts & history',
        actions: [
          if (_tabIdx == 2 && auth.isAuthenticated)
            GruhaIconButton(
              icon: GruhaIcons.plus,
              size: 34,
              iconSize: 16,
              backgroundColor: g.primary,
              color: g.onPrimary,
              onPressed: _openCreateAlert,
              semanticLabel: 'New search alert',
            ),
        ],
      ),
      body: !auth.isAuthenticated
          ? GruhaEmptyState(
              icon: GruhaIcons.lock,
              title: 'Sign in required',
              message:
                  'Sign in to view your scheduled visits, enquiries, saved search alerts, and recently viewed homes.',
              actionLabel: 'Sign In',
              onAction: () => context.push('/login'),
            )
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  color: g.surface,
                  child: GruhaSegmentedTabs(
                    tabs: _tabs,
                    activeIndex: _tabIdx,
                    onChanged: (i) => setState(() => _tabIdx = i),
                  ),
                ),
                const GruhaDivider(),
                Expanded(
                  child: switch (_tabIdx) {
                    0 => _VisitsTab(onOpenPass: _openGatePass),
                    1 => const _EnquiriesTab(),
                    2 => _AlertsTab(onCreate: _openCreateAlert),
                    _ => const _RecentTab(),
                  },
                ),
              ],
            ),
    );
  }
}

class _VisitsTab extends ConsumerWidget {
  final ValueChanged<VisitItem> onOpenPass;
  const _VisitsTab({required this.onOpenPass});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myVisitsProvider);
    return async.when(
      loading: () => const GruhaLoadingView(message: 'Loading visits…'),
      error: (_, __) => GruhaErrorView(
        message: 'Could not load your site visits.',
        onRetry: () => ref.invalidate(myVisitsProvider),
      ),
      data: (visits) {
        if (visits.isEmpty) {
          return GruhaEmptyState(
            icon: GruhaIcons.calendar,
            title: 'No site visits yet',
            message: 'Open any property and schedule a free site visit.',
            actionLabel: 'Browse Properties',
            onAction: () => context.go('/search'),
          );
        }
        return GruhaPullToRefresh(
          onRefresh: () async {
            ref.invalidate(myVisitsProvider);
            await ref.read(myVisitsProvider.future);
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: visits.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final v = visits[i];
              final status = v.status.toLowerCase();
              final cancelled = status.contains('cancel');
              final tone = cancelled
                  ? GruhaBadgeTone.danger
                  : status.contains('confirm')
                      ? GruhaBadgeTone.emerald
                      : GruhaBadgeTone.amber;
              return GruhaCard(
                elevated: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            v.propertyTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.gType.h3,
                          ),
                        ),
                        GruhaBadge(label: v.status, tone: tone),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${v.date} · ${v.timeSlot}',
                      style: context.gType.subtext,
                    ),
                    if (v.gatePasscode != null && v.gatePasscode!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Passcode: ${v.gatePasscode}',
                        style: context.gType.bodyStrong.copyWith(
                          color: AppColors.steel,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GruhaButton(
                            label: 'Gate pass',
                            size: GruhaButtonSize.sm,
                            onPressed: () => onOpenPass(v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GruhaButton(
                            label: 'View Home',
                            variant: GruhaButtonVariant.outline,
                            size: GruhaButtonSize.sm,
                            onPressed: () =>
                                context.push('/properties/${v.propertyId}'),
                          ),
                        ),
                        if (!cancelled) ...[
                          const SizedBox(width: 8),
                          GruhaIconButton(
                            icon: GruhaIcons.close,
                            size: 34,
                            iconSize: 15,
                            color: context.gruha.danger,
                            onPressed: () async {
                              final ok = await showGruhaConfirm(
                                context,
                                title: 'Cancel Visit?',
                                message:
                                    'Are you sure you want to cancel this site visit?',
                                confirmLabel: 'Cancel Visit',
                                destructive: true,
                              );
                              if (!ok) return;
                              try {
                                await ref
                                    .read(engagementServiceProvider)
                                    .updateVisitStatus(v.id, 'Cancelled');
                                ref.invalidate(myVisitsProvider);
                                if (context.mounted) {
                                  context.showToast('Visit cancelled',
                                      isSuccess: true);
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  context.showToast(
                                    e is AppException
                                        ? e.message
                                        : 'Failed to update visit.',
                                    isError: true,
                                  );
                                }
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _EnquiriesTab extends ConsumerWidget {
  const _EnquiriesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null || !user.isLister) {
      return GruhaEmptyState(
        icon: GruhaIcons.messageSquare,
        title: 'Lister inbox only',
        message:
            'Switch to Owner, Agent, or Builder role in Profile to view incoming buyer enquiries.',
        actionLabel: 'Open Profile',
        onAction: () => context.go('/profile'),
      );
    }

    final async = ref.watch(ownerEnquiriesProvider);
    return async.when(
      loading: () => const GruhaLoadingView(message: 'Loading enquiries…'),
      error: (_, __) => GruhaErrorView(
        message: 'Could not load incoming enquiries.',
        onRetry: () => ref.invalidate(ownerEnquiriesProvider),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const GruhaEmptyState(
            icon: GruhaIcons.messageSquare,
            title: 'No enquiries yet',
            message: 'Enquiries sent on your listings will appear here.',
          );
        }
        return GruhaPullToRefresh(
          onRefresh: () async {
            ref.invalidate(ownerEnquiriesProvider);
            await ref.read(ownerEnquiriesProvider.future);
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final e = list[i];
              return GruhaCard(
                elevated: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(e.name, style: context.gType.h3),
                        ),
                        GruhaBadge(
                          label: e.stageName,
                          tone: GruhaBadgeTone.gold,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(e.propertyTitle, style: context.gType.subtext),
                    const SizedBox(height: 8),
                    Text(e.message, style: context.gType.body.copyWith(fontSize: 13)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.phone,
                            style: context.gType.label,
                          ),
                        ),
                        GruhaButton(
                          label: 'Copy Phone',
                          variant: GruhaButtonVariant.outline,
                          size: GruhaButtonSize.sm,
                          expand: false,
                          icon: GruhaIcons.copy,
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: e.phone));
                            context.showToast('Phone copied', isSuccess: true);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _AlertsTab extends ConsumerWidget {
  final VoidCallback onCreate;
  const _AlertsTab({required this.onCreate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myAlertsProvider);
    return async.when(
      loading: () => const GruhaLoadingView(message: 'Loading alerts…'),
      error: (_, __) => GruhaErrorView(
        message: 'Could not load search alerts.',
        onRetry: () => ref.invalidate(myAlertsProvider),
      ),
      data: (alerts) {
        if (alerts.isEmpty) {
          return GruhaEmptyState(
            icon: GruhaIcons.bell,
            title: 'No search alerts yet',
            message:
                'Get notified when matching verified homes appear in your preferred locality.',
            actionLabel: 'Create Alert',
            onAction: onCreate,
          );
        }
        return GruhaPullToRefresh(
          onRefresh: () async {
            ref.invalidate(myAlertsProvider);
            await ref.read(myAlertsProvider.future);
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: alerts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final a = alerts[i];
              return GruhaCard(
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.gruha.accentSoft,
                        borderRadius: GruhaRadius.mdAll,
                      ),
                      child: const GruhaIcon(
                        GruhaIcons.bell,
                        size: 17,
                        color: AppColors.steel,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${a.category} in ${(a.locality?.isNotEmpty ?? false) ? "${a.locality}, " : ""}${a.city}',
                            style: context.gType.title,
                          ),
                          if (a.bhk != null && a.bhk!.isNotEmpty)
                            Text('${a.bhk} BHK', style: context.gType.caption),
                        ],
                      ),
                    ),
                    GruhaIconButton(
                      icon: GruhaIcons.trash,
                      size: 34,
                      iconSize: 15,
                      color: context.gruha.danger,
                      onPressed: () async {
                        try {
                          await ref
                              .read(engagementServiceProvider)
                              .deleteAlert(a.id);
                          ref.invalidate(myAlertsProvider);
                          if (context.mounted) {
                            context.showToast('Alert removed', isSuccess: true);
                          }
                        } catch (e) {
                          if (context.mounted) {
                            context.showToast(
                              e is AppException
                                  ? e.message
                                  : 'Could not delete alert.',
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
        );
      },
    );
  }
}

class _RecentTab extends ConsumerWidget {
  const _RecentTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myRecentlyViewedProvider);
    return async.when(
      loading: () => const GruhaLoadingView(message: 'Loading history…'),
      error: (_, __) => GruhaErrorView(
        message: 'Could not load recently viewed properties.',
        onRetry: () => ref.invalidate(myRecentlyViewedProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return GruhaEmptyState(
            icon: GruhaIcons.clock,
            title: 'Nothing viewed yet',
            message: 'Properties you inspect will appear here for quick access.',
            actionLabel: 'Explore Homes',
            onAction: () => context.go('/search'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final item = items[i];
            return GruhaCard(
              onTap: () => context.push('/properties/${item.propertyId}'),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.gruha.subtle,
                      borderRadius: GruhaRadius.mdAll,
                    ),
                    child: GruhaIcon(
                      GruhaIcons.home,
                      size: 18,
                      color: context.gruha.heading,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.gType.title,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.formatCompact(item.price),
                          style: context.gType.bodyStrong.copyWith(
                            color: AppColors.steel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GruhaIcon(
                    GruhaIcons.chevronRight,
                    size: 16,
                    color: context.gruha.muted,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _CreateAlertSheet extends ConsumerStatefulWidget {
  final List<String> cities;
  const _CreateAlertSheet({required this.cities});

  @override
  ConsumerState<_CreateAlertSheet> createState() => _CreateAlertSheetState();
}

class _CreateAlertSheetState extends ConsumerState<_CreateAlertSheet> {
  static const _cats = ['Buy', 'Rent', 'PG', 'Plots', 'Commercial'];
  late String _city;
  String _cat = 'Buy';
  final _localityC = TextEditingController();
  final _bhkC = TextEditingController();
  final _budgetC = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _city = widget.cities.isNotEmpty ? widget.cities.first : 'Hyderabad';
  }

  @override
  void dispose() {
    _localityC.dispose();
    _bhkC.dispose();
    _budgetC.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(engagementServiceProvider).createAlert(
            city: _city,
            locality: _localityC.text,
            category: _cat,
            bhk: _bhkC.text,
            maxBudget: _budgetC.text,
          );
      ref.invalidate(myAlertsProvider);
      if (!mounted) return;
      context.showToast('Search alert created!', isSuccess: true);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      context.showToast(
        e is AppException ? e.message : 'Could not create alert.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Create Search Alert', style: context.gType.h2),
          const SizedBox(height: 12),
          GruhaDropdownField<String>(
            label: 'City',
            hint: 'Select city',
            value: _city,
            items: widget.cities.isNotEmpty ? widget.cities : const ['Hyderabad'],
            itemLabel: (c) => c,
            onChanged: (c) => setState(() => _city = c),
          ),
          const SizedBox(height: 10),
          GruhaDropdownField<String>(
            label: 'Category',
            hint: 'Category',
            value: _cat,
            items: _cats,
            itemLabel: (c) => c,
            onChanged: (c) => setState(() => _cat = c),
          ),
          const SizedBox(height: 10),
          GruhaTextField(
            controller: _localityC,
            label: 'Locality (optional)',
            hint: 'e.g. Kokapet, Gachibowli',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GruhaTextField(
                  controller: _bhkC,
                  label: 'BHK (optional)',
                  hint: 'e.g. 2 or 3',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GruhaTextField(
                  controller: _budgetC,
                  label: 'Max Budget (optional)',
                  hint: 'e.g. 12000000',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GruhaButton(
            label: 'Save Alert',
            icon: GruhaIcons.bell,
            isLoading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

