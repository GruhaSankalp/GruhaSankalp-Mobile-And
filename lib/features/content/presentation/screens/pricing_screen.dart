import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/text_cleaner.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/content_service.dart';

/// Plans & Subscriptions screen matching web `/pricing`.
class PricingScreen extends ConsumerStatefulWidget {
  const PricingScreen({super.key});

  @override
  ConsumerState<PricingScreen> createState() => _PricingScreenState();
}

class _PricingScreenState extends ConsumerState<PricingScreen> {
  static const _roleNames = ['Buyer', 'Owner', 'Agent', 'Builder'];
  int _selectedIdx = 0;
  List<PlanItem> _plans = const [];
  bool _loading = true;
  String? _subscribingId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final userRole = ref.read(authNotifierProvider).user?.roleName;
    if (userRole != null) {
      final idx = _roleNames.indexWhere((r) => r.toLowerCase() == userRole.toLowerCase());
      if (idx >= 0) _selectedIdx = idx;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final plans = await ref
          .read(contentServiceProvider)
          .getPlans(role: _roleNames[_selectedIdx]);
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is AppException ? e.message : 'Could not load plans.';
        _loading = false;
      });
    }
  }

  Future<void> _subscribe(PlanItem plan) async {
    final auth = ref.read(authNotifierProvider);
    if (!auth.isAuthenticated) {
      context.showToast('Sign in to activate a plan', isWarning: true);
      context.push('/login');
      return;
    }
    setState(() => _subscribingId = plan.id);
    try {
      final service = ref.read(contentServiceProvider);
      final String message;
      if (plan.price > 0) {
        // Online payment is not connected yet, so paid plans go to the team.
        final user = auth.user!;
        await service.createSupportTicket(
          name: user.fullName ?? user.phoneNumber,
          email: (user.email ?? '').isEmpty ? 'Not provided' : user.email!,
          subject: 'Plan request: ${plan.name}',
          message: 'I would like the ${plan.name} plan for ${plan.roleName} accounts. Please contact me about payment. Phone: ${user.phoneNumber}',
        );
        message = 'Request sent. Our team will contact you.';
      } else {
        final sub = await service.subscribe(plan.id);
        ref.invalidate(mySubscriptionProvider);
        message = '${sub.planName} plan is active';
      }
      if (!mounted) return;
      setState(() => _subscribingId = null);
      context.showToast(message, isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _subscribingId = null);
      context.showToast(
        e is AppException ? e.message : 'Subscription failed.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final auth = ref.watch(authNotifierProvider);
    final subAsync = auth.isAuthenticated ? ref.watch(mySubscriptionProvider) : null;

    return GruhaScaffold(
      topBar: const GruhaTopBar(
        title: 'Plans & Pricing',
        subtitle: 'Subscriptions for buyers, owners, agents & builders',
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            color: g.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subAsync != null)
                  subAsync.maybeWhen(
                    data: (sub) => sub == null || !sub.isActive
                        ? const SizedBox.shrink()
                        : Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: g.emeraldSoft,
                              borderRadius: GruhaRadius.lgAll,
                              border: Border.all(color: g.emerald.withValues(alpha: 0.35)),
                            ),
                            child: Row(
                              children: [
                                GruhaIcon(GruhaIcons.award, size: 18, color: g.emerald),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Active Plan: ${sub.planName}',
                                        style: context.gType.bodyStrong.copyWith(color: g.emerald),
                                      ),
                                      if (sub.endsAt != null)
                                        Text(
                                          'Valid until ${DateFormat('dd MMM yyyy').format(sub.endsAt!.toLocal())}',
                                          style: context.gType.caption,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                GruhaSegmentedTabs(
                  tabs: _roleNames,
                  activeIndex: _selectedIdx,
                  onChanged: (idx) {
                    setState(() => _selectedIdx = idx);
                    _load();
                  },
                ),
              ],
            ),
          ),
          const GruhaDivider(),
          Expanded(
            child: _loading
                ? const GruhaLoadingView(message: 'Loading plans…')
                : _error != null
                    ? GruhaErrorView(message: _error!, onRetry: _load)
                    : _plans.isEmpty
                        ? const GruhaEmptyState(
                            icon: GruhaIcons.wallet,
                            title: 'No plans available',
                            message: 'Try switching to another account role tab.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _plans.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final plan = _plans[i];
                              final user = auth.user;
                              final eligible = user == null ||
                                  user.isAdmin ||
                                  user.roleId == plan.roleId;
                              final isActivePlan = subAsync?.valueOrNull?.isActive == true &&
                                  subAsync?.valueOrNull?.planName.toLowerCase() ==
                                      plan.name.toLowerCase();

                              return GruhaCard(
                                elevated: true,
                                border: isActivePlan
                                    ? Border.all(color: g.emerald, width: 1.4)
                                    : Border.all(color: g.border),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(plan.name, style: context.gType.h2),
                                        ),
                                        GruhaBadge(
                                          label: isActivePlan ? 'Active' : plan.roleName,
                                          tone: isActivePlan
                                              ? GruhaBadgeTone.emerald
                                              : GruhaBadgeTone.gold,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          plan.price <= 0
                                              ? 'Free'
                                              : CurrencyFormatter.formatFull(plan.price),
                                          style: context.gType.display.copyWith(
                                            fontSize: 26,
                                            color: g.isDark
                                                ? const Color(0xFFFFFFFF)
                                                : AppColors.navy950,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '/ ${plan.durationDays} days',
                                          style: context.gType.subtext,
                                        ),
                                      ],
                                    ),
                                    if (plan.features.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      const GruhaDivider(),
                                      const SizedBox(height: 10),
                                      for (final f in plan.features)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 6),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              GruhaIcon(
                                                GruhaIcons.checkCircle,
                                                size: 15,
                                                color: g.emerald,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  TextCleaner.feature(f),
                                                  style: context.gType.body
                                                      .copyWith(fontSize: 13),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                    const SizedBox(height: 12),
                                    GruhaButton(
                                      label: isActivePlan
                                          ? 'Current Plan'
                                          : eligible
                                              ? plan.price > 0 ? 'Request ${plan.name}' : 'Choose ${plan.name}'
                                              : 'For ${plan.roleName} accounts',
                                      variant: isActivePlan
                                          ? GruhaButtonVariant.secondary
                                          : (plan.price > 0
                                              ? GruhaButtonVariant.gold
                                              : GruhaButtonVariant.primary),
                                      isLoading: _subscribingId == plan.id,
                                      onPressed: isActivePlan || !eligible
                                          ? null
                                          : () => _subscribe(plan),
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

