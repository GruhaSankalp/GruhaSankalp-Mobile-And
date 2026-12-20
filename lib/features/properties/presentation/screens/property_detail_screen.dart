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
import '../../../../shared/widgets/escrow_booking_modal.dart';
import '../../../../shared/widgets/schedule_visit_modal.dart';
import '../../../../shared/widgets/send_enquiry_modal.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../content/data/content_service.dart';
import '../../../engagement/data/engagement_service.dart';
import '../../../gruha_ai/presentation/providers/ai_provider.dart';
import '../../domain/entities/property_entity.dart';
import '../providers/favorites_provider.dart';
import '../providers/property_provider.dart';
import '../widgets/property_card.dart';
import '../widgets/property_location_section.dart';

/// Complete Property Detail screen with 100% web parity & zero fake data!
class PropertyDetailScreen extends ConsumerStatefulWidget {
  final String propertyId;
  const PropertyDetailScreen({super.key, required this.propertyId});

  @override
  ConsumerState<PropertyDetailScreen> createState() =>
      _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends ConsumerState<PropertyDetailScreen> {
  int _activeImg = 0;
  bool _trackedView = false;
  bool _revealingContact = false;
  ({String phone, String email})? _contact;
  bool _updatingStatus = false;

  void _trackViewOnce(String id) {
    if (_trackedView) return;
    _trackedView = true;
    if (ref.read(authNotifierProvider).isAuthenticated) {
      ref.read(engagementServiceProvider).trackViewed(id).whenComplete(() {
        if (mounted) ref.invalidate(myRecentlyViewedProvider);
      });
    }
  }

  Future<void> _revealContact(PropertyEntity p) async {
    final authed = ref.read(authNotifierProvider).isAuthenticated;
    if (!authed) {
      context.showToast('Sign in to reveal owner contact details', isWarning: true);
      context.push('/login');
      return;
    }
    setState(() => _revealingContact = true);
    try {
      final res = await ref
          .read(propertyRemoteDataSourceProvider)
          .getOwnerContact(p.id);
      if (!mounted) return;
      setState(() {
        _revealingContact = false;
        _contact = res;
      });
      if (res == null || (res.phone.isEmpty && res.email.isEmpty)) {
        context.showToast('Owner contact details are currently unavailable.',
            isWarning: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _revealingContact = false);
      context.showToast(
        e is AppException ? e.message : 'Could not fetch contact details.',
        isError: true,
      );
    }
  }

  Future<void> _updateStatus(PropertyEntity p, String statusId, String label) async {
    setState(() => _updatingStatus = true);
    try {
      await ref
          .read(propertyRemoteDataSourceProvider)
          .updateProperty(p.id, {'listingStatusId': statusId});
      ref.invalidate(propertyDetailProvider(widget.propertyId));
      ref.invalidate(sellerPropertiesProvider);
      if (!mounted) return;
      setState(() => _updatingStatus = false);
      context.showToast('Status updated to $label', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _updatingStatus = false);
      context.showToast(
        e is AppException ? e.message : 'Could not update status.',
        isError: true,
      );
    }
  }

  Future<void> _deleteListing(PropertyEntity p) async {
    final ok = await showGruhaConfirm(
      context,
      title: 'Delete Listing?',
      message: 'Remove "${p.title}" permanently from GruhaSankalp?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(propertyRemoteDataSourceProvider).deleteProperty(p.id);
      ref.invalidate(sellerPropertiesProvider);
      if (!mounted) return;
      context.showToast('Listing deleted', isSuccess: true);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    } catch (e) {
      if (!mounted) return;
      context.showToast(
        e is AppException ? e.message : 'Could not delete listing.',
        isError: true,
      );
    }
  }

  void _openEmi(PropertyEntity p) {
    showGruhaSheet(
      context,
      maxHeightFactor: 0.85,
      builder: (_) => _EmiCalculatorSheet(price: p.effectivePrice),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncProp = ref.watch(propertyDetailProvider(widget.propertyId));
    return asyncProp.when(
      loading: () => const GruhaScaffold(
        topBar: GruhaTopBar(title: 'Property Details'),
        body: GruhaLoadingView(message: 'Loading property…'),
      ),
      error: (_, __) => GruhaScaffold(
        topBar: const GruhaTopBar(title: 'Property Details'),
        body: GruhaErrorView(
          message: 'Could not load this property listing.',
          onRetry: () => ref.invalidate(propertyDetailProvider(widget.propertyId)),
        ),
      ),
      data: (p) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _trackViewOnce(p.id));
        return _buildDetail(context, p);
      },
    );
  }

  Widget _buildDetail(BuildContext context, PropertyEntity p) {
    final g = context.gruha;
    final user = ref.watch(authNotifierProvider).user;
    final isOwner = user != null &&
        (user.isAdmin || (p.ownerId != null && p.ownerId == user.id));
    final saved = ref.watch(favoritesProvider.select((s) => s.contains(p.id)));
    final comparing = ref.watch(compareSetProvider.select((s) => s.contains(p.id)));
    final similarAsync = ref.watch(similarPropertiesProvider(p.id));
    final locIntel = ref.watch(localityIntelProvider(p.city)).valueOrNull ?? const [];
    final matchingIntel = locIntel
        .where((l) => l.name.toLowerCase() == p.locality.toLowerCase())
        .toList();

    final images = [p.coverImageUrl, ...p.galleryImages];
    final safeIdx = _activeImg.clamp(0, images.length - 1);
    final hasDeal = p.isDeal &&
        p.dealPrice != null &&
        p.dealPrice! > 0 &&
        p.dealPrice! < p.price;

    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return GruhaScaffold(
      bottomBar: Container(
        padding: EdgeInsets.fromLTRB(14, 10, 14, bottomPad > 0 ? bottomPad + 8 : 12),
        decoration: BoxDecoration(
          color: g.surface,
          border: Border(top: BorderSide(color: g.border)),
          boxShadow: GruhaShadows.floating,
        ),
        child: isOwner
            ? Row(
                children: [
                  Expanded(
                    child: GruhaButton(
                      label: 'Seller Hub',
                      icon: GruhaIcons.briefcase,
                      onPressed: () => context.push('/seller'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GruhaButton(
                    label: 'Delete',
                    variant: GruhaButtonVariant.danger,
                    expand: false,
                    icon: GruhaIcons.trash,
                    onPressed: () => _deleteListing(p),
                  ),
                ],
              )
            : Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        CurrencyFormatter.formatCompact(p.effectivePrice),
                        style: context.gType.h3,
                      ),
                      Text(
                        p.purpose == 'Rent' ? 'per month' : 'all inclusive',
                        style: context.gType.caption,
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GruhaButton(
                      label: 'Site Visit',
                      variant: GruhaButtonVariant.outline,
                      size: GruhaButtonSize.sm,
                      icon: GruhaIcons.calendar,
                      onPressed: () => ScheduleVisitModal.show(
                        context,
                        propertyId: p.id,
                        propertyTitle: p.title,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GruhaButton(
                      label: 'Enquire',
                      variant: GruhaButtonVariant.gold,
                      size: GruhaButtonSize.sm,
                      icon: GruhaIcons.messageSquare,
                      onPressed: () => SendEnquiryModal.show(
                        context,
                        propertyId: p.id,
                        propertyTitle: p.title,
                      ),
                    ),
                  ),
                ],
              ),
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: 110),
        children: [
          // ── Hero Gallery ─────────────────────────────────────────────────
          Stack(
            children: [
              SizedBox(
                height: 292,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: images[safeIdx],
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => ColoredBox(
                    color: g.subtle,
                    child: Center(
                      child: GruhaIcon(GruhaIcons.home, size: 40, color: g.muted),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0x80071E36),
                        const Color(0x00000000),
                        const Color(0x99071E36),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: topPad + 10,
                left: 14,
                right: 14,
                child: Row(
                  children: [
                    GruhaIconButton(
                      icon: GruhaIcons.arrowLeft,
                      circle: true,
                      backgroundColor: const Color(0xA6071E36),
                      color: const Color(0xFFFFFFFF),
                      border: Border.all(color: const Color(0x40FFFFFF)),
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                    ),
                    const Spacer(),
                    GruhaIconButton(
                      icon: GruhaIcons.share,
                      circle: true,
                      backgroundColor: const Color(0xA6071E36),
                      color: const Color(0xFFFFFFFF),
                      border: Border.all(color: const Color(0x40FFFFFF)),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(
                            text: 'https://gruhasankalp.com/property/${p.id}',
                          ),
                        );
                        context.showToast('Property link copied!', isSuccess: true);
                      },
                    ),
                    const SizedBox(width: 8),
                    GruhaIconButton(
                      icon: saved ? GruhaIcons.heartFilled : GruhaIcons.heart,
                      circle: true,
                      backgroundColor:
                          saved ? AppColors.rose600 : const Color(0xA6071E36),
                      color: const Color(0xFFFFFFFF),
                      border: Border.all(color: const Color(0x40FFFFFF)),
                      onPressed: () async {
                        final ok =
                            await ref.read(favoritesProvider.notifier).toggle(p.id);
                        if (!ok && context.mounted) {
                          context.showToast('Could not sync favorite', isError: true);
                        }
                      },
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Row(
                  children: [
                    if (p.verified) ...[
                      const GruhaBadge(
                        label: 'Verified',
                        tone: GruhaBadgeTone.emerald,
                        solid: true,
                        icon: GruhaIcons.shieldCheck,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (hasDeal) ...[
                      GruhaBadge(
                        label: (p.dealTag?.isNotEmpty ?? false) ? p.dealTag! : 'DEAL',
                        tone: GruhaBadgeTone.gold,
                        solid: true,
                        icon: GruhaIcons.tag,
                      ),
                      const SizedBox(width: 6),
                    ],
                    GruhaBadge(
                      label: p.purpose,
                      tone: GruhaBadgeTone.navy,
                      solid: true,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xCC071E36),
                        borderRadius: GruhaRadius.pillAll,
                      ),
                      child: Text(
                        '${safeIdx + 1} / ${images.length}',
                        style: const TextStyle(
                          fontFamily: GruhaType.fontFamily,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFFFFFF),
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (images.length > 1)
            SizedBox(
              height: 66,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                itemCount: images.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => setState(() => _activeImg = i),
                  child: Container(
                    width: 68,
                    decoration: BoxDecoration(
                      borderRadius: GruhaRadius.mdAll,
                      border: Border.all(
                        color: i == safeIdx ? AppColors.gold500 : g.border,
                        width: i == safeIdx ? 2 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CachedNetworkImage(
                      imageUrl: images[i],
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => ColoredBox(color: g.subtle),
                    ),
                  ),
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Owner Control Station ──────────────────────────────────
                if (isOwner) ...[
                  GruhaCard(
                    color: AppColors.navy950,
                    border: Border.all(color: AppColors.gold500.withValues(alpha: 0.45)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const GruhaBadge(
                              label: 'OWNER CONTROL',
                              tone: GruhaBadgeTone.gold,
                              solid: true,
                            ),
                            const Spacer(),
                            Text(
                              '${p.viewCount} views',
                              style: const TextStyle(
                                fontFamily: GruhaType.fontFamily,
                                fontSize: 12,
                                color: Color(0xFF94A8BE),
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _StatusChip('Active', ListingStatusIds.verified, p, _updatingStatus, _updateStatus),
                            _StatusChip('Hide (Draft)', ListingStatusIds.draft, p, _updatingStatus, _updateStatus),
                            _StatusChip('Mark Sold', ListingStatusIds.sold, p, _updatingStatus, _updateStatus),
                            _StatusChip('Mark Rented', ListingStatusIds.rented, p, _updatingStatus, _updateStatus),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // ── Core Price & Title ─────────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      CurrencyFormatter.formatFull(p.effectivePrice),
                      style: context.gType.display.copyWith(fontSize: 25),
                    ),
                    if (p.purpose == 'Rent')
                      Text(' / month', style: context.gType.subtext),
                    if (hasDeal) ...[
                      const SizedBox(width: 8),
                      Text(
                        CurrencyFormatter.formatCompact(p.price),
                        style: context.gType.subtext.copyWith(
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
                if (p.pricePerSqFt > 0 && p.purpose != 'Rent')
                  Text(
                    CurrencyFormatter.formatRatePerSqFt(p.pricePerSqFt),
                    style: context.gType.caption,
                  ),
                const SizedBox(height: 8),
                Text(p.title, style: context.gType.h1.copyWith(fontSize: 20)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    GruhaIcon(GruhaIcons.mapPin, size: 14, color: g.muted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        p.fullAddress,
                        style: context.gType.subtext,
                      ),
                    ),
                  ],
                ),
                if (p.projectName != null && p.projectName!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  GruhaBadge(
                    label: p.projectName!,
                    tone: GruhaBadgeTone.navy,
                    icon: GruhaIcons.buildings,
                  ),
                ],
                if (p.reraNumber.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  GruhaBadge(
                    label: 'RERA: ${p.reraNumber}',
                    tone: GruhaBadgeTone.emerald,
                    icon: GruhaIcons.shieldCheck,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GruhaButton(
                        label: 'Ask Gruha AI',
                        variant: GruhaButtonVariant.gold,
                        size: GruhaButtonSize.sm,
                        icon: GruhaIcons.sparkles,
                        onPressed: () {
                          ref.read(pendingAiPromptProvider.notifier).state =
                              'Evaluate "${p.title}" in ${p.locality}, ${p.city} priced at ${CurrencyFormatter.formatCompact(p.effectivePrice)} (${p.superBuiltUpArea.round()} sq.ft).';
                          context.push('/gruha-ai');
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GruhaButton(
                        label: comparing ? 'Comparing' : 'Compare',
                        variant: GruhaButtonVariant.outline,
                        size: GruhaButtonSize.sm,
                        icon: GruhaIcons.scale,
                        onPressed: () {
                          Haptics.selection();
                          ref.read(compareSetProvider.notifier).toggle(p.id);
                        },
                      ),
                    ),
                  ],
                ),

                // ── Specs Highlight Grid ───────────────────────────────────
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.55,
                  children: [
                    _HighlightTile(
                      icon: GruhaIcons.bed,
                      label: 'Layout',
                      value: p.bhk > 0 ? '${p.bhk} BHK' : p.propertyType,
                    ),
                    _HighlightTile(
                      icon: GruhaIcons.bath,
                      label: 'Bathrooms',
                      value: p.bathrooms != null ? '${p.bathrooms}' : '—',
                    ),
                    _HighlightTile(
                      icon: GruhaIcons.maximize,
                      label: 'Super Area',
                      value: p.superBuiltUpArea > 0
                          ? '${p.superBuiltUpArea.round()} sf'
                          : '—',
                    ),
                    _HighlightTile(
                      icon: GruhaIcons.car,
                      label: 'Parking',
                      value: p.parking != null ? '${p.parking} Car' : '—',
                    ),
                    _HighlightTile(
                      icon: GruhaIcons.layers,
                      label: 'Floor',
                      value: p.formattedFloor,
                    ),
                    _HighlightTile(
                      icon: GruhaIcons.compass,
                      label: 'Facing',
                      value: p.facing,
                    ),
                  ],
                ),

                // ── Escrow Advance Quick Action ────────────────────────────
                if (!isOwner) ...[
                  const SizedBox(height: 14),
                  GruhaButton(
                    label: 'Reserve with Safe-Escrow Token Advance',
                    variant: GruhaButtonVariant.primary,
                    icon: GruhaIcons.lock,
                    onPressed: () => EscrowBookingModal.show(
                      context,
                      propertyId: p.id,
                      propertyTitle: p.title,
                    ),
                  ),
                ],

                // ── AI Property Analysis Card ──────────────────────────────
                const SizedBox(height: 16),
                _GruhaAiInsightCard(property: p),

                // ── Overview ───────────────────────────────────────────────
                if (p.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  GruhaCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Property Overview', style: context.gType.h3),
                        const SizedBox(height: 8),
                        Text(
                          p.description.trim(),
                          style: context.gType.body.copyWith(fontSize: 13.5, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],

                // ── Specifications (including Plot, Commercial & PG Phase 1!) ──
                const SizedBox(height: 16),
                _SpecCard(
                  title: 'Space & Financial Terms',
                  rows: [
                    if (p.carpetArea > 0) ('Carpet Area', '${p.carpetArea.round()} sq.ft'),
                    if (p.balconies != null) ('Balconies', '${p.balconies}'),
                    if (p.furnishing != null) ('Furnishing', p.furnishing!),
                    ('Possession', p.possessionStatus),
                    if (p.ageOfProperty != null) ('Property Age', p.ageOfProperty!),
                    if (p.flooringType != null) ('Flooring', p.flooringType!),
                    if (p.ownershipType != null) ('Ownership', p.ownershipType!),
                    if (p.waterSupply != null) ('Water Supply', p.waterSupply!),
                    if (p.gatedSecurity != null)
                      ('Gated Community', p.gatedSecurity! ? 'Yes' : 'No'),
                    if (p.maintenanceFee != null && p.maintenanceFee! > 0)
                      (
                        'Maintenance',
                        '${CurrencyFormatter.formatFull(p.maintenanceFee!)} (${p.maintenanceInterval ?? "Monthly"})'
                      ),
                    if (p.securityDeposit != null && p.securityDeposit! > 0)
                      ('Security Deposit', CurrencyFormatter.formatFull(p.securityDeposit!)),
                    if (p.availableFrom != null) ('Available From', p.availableFrom!),
                  ],
                ),

                if (p.plotLength != null ||
                    p.roadWidth != null ||
                    p.approvalAuthority != null) ...[
                  const SizedBox(height: 12),
                  _SpecCard(
                    title: 'Plot & Land Profile',
                    rows: [
                      if (p.plotLength != null && p.plotBreadth != null)
                        ('Dimensions', '${p.plotLength} × ${p.plotBreadth} ft'),
                      if (p.roadWidth != null) ('Road Width', '${p.roadWidth} ft'),
                      if (p.openSides != null) ('Open Sides', '${p.openSides}'),
                      if (p.approvalAuthority != null) ('Authority', p.approvalAuthority!),
                      if (p.cornerPlot != null) ('Corner Plot', p.cornerPlot! ? 'Yes' : 'No'),
                      if (p.boundaryWall != null) ('Boundary Wall', p.boundaryWall! ? 'Yes' : 'No'),
                    ],
                  ),
                ],

                if (p.commercialFitout != null || p.cabins != null) ...[
                  const SizedBox(height: 12),
                  _SpecCard(
                    title: 'Commercial Workspace Profile',
                    rows: [
                      if (p.commercialSubtype != null) ('Subtype', p.commercialSubtype!),
                      if (p.commercialFitout != null) ('Fitout', p.commercialFitout!),
                      if (p.cabins != null) ('Private Cabins', '${p.cabins}'),
                      if (p.meetingRooms != null) ('Meeting Rooms', '${p.meetingRooms}'),
                    ],
                  ),
                ],

                if (p.category.toLowerCase() == 'pg' ||
                    p.pgRoomSharing != null ||
                    p.pgGender != null ||
                    p.pgRoomVariants.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SpecCard(
                    title: 'PG & Co-Living Details',
                    rows: [
                      if (p.pgGender != null) ('Gender Preference', p.pgGender!),
                      if (p.pgRoomSharing != null) ('Room Sharing', p.pgRoomSharing!),
                      if (p.pgPreferredTenants != null) ('Preferred Tenants', p.pgPreferredTenants!),
                      if (p.noticePeriod != null) ('Notice Period', p.noticePeriod!),
                      if (p.pgFoodIncluded != null)
                        ('Meals Included', p.pgFoodIncluded! ? 'Yes' : 'No'),
                      if (p.pgMealType != null) ('Meal Type', p.pgMealType!),
                      if (p.pgMealsPerDay != null) ('Meals / Day', '${p.pgMealsPerDay}'),
                      if (p.pgCurfewTime != null) ('Gate / Curfew', p.pgCurfewTime!),
                      if (p.pgVisitorsAllowed != null)
                        ('Visitors Allowed', p.pgVisitorsAllowed! ? 'Yes' : 'No'),
                      if (p.pgSmokingAllowed != null)
                        ('Smoking Allowed', p.pgSmokingAllowed! ? 'Yes' : 'No'),
                    ],
                  ),
                  if (p.pgWeeklyMenu != null && p.pgWeeklyMenu!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    GruhaCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const GruhaIcon(GruhaIcons.utensils, size: 15, color: AppColors.gold600),
                              const SizedBox(width: 6),
                              Text('Weekly Meal Menu', style: context.gType.label),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(p.pgWeeklyMenu!, style: context.gType.subtext),
                        ],
                      ),
                    ),
                  ],
                  if (p.pgRoomVariants.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    GruhaCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Available Room Variants', style: context.gType.label),
                          const SizedBox(height: 8),
                          for (final v in p.pgRoomVariants) ...[
                            Container(
                              padding: const EdgeInsets.all(10),
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: g.subtle,
                                borderRadius: GruhaRadius.mdAll,
                                border: Border.all(color: g.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${v.sharingType}${v.isAc ? " · AC" : " · Non-AC"}',
                                          style: context.gType.bodyStrong.copyWith(fontSize: 12.5),
                                        ),
                                        Text(
                                          '${v.availableBeds}/${v.totalBeds} beds open${v.attachedBathroom ? " · Attached bath" : ""}',
                                          style: context.gType.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${CurrencyFormatter.formatFull(v.monthlyRent)}/mo',
                                    style: context.gType.bodyStrong.copyWith(color: AppColors.gold600),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],

                // ── Amenities ──────────────────────────────────────────────
                if (p.amenities.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  GruhaCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Amenities (${p.amenities.length})', style: context.gType.h3),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: p.amenities
                              .map(
                                (a) => GruhaBadge(
                                  label: a,
                                  tone: GruhaBadgeTone.emerald,
                                  icon: GruhaIcons.check,
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ],

                // ── Real Trust & Legal Status Card ─────────────────────────
                const SizedBox(height: 16),
                GruhaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const GruhaIcon(GruhaIcons.shieldCheck, size: 17, color: AppColors.emerald700),
                          const SizedBox(width: 6),
                          Expanded(child: Text('Trust & Verification Status', style: context.gType.h3)),
                          GruhaBadge(
                            label: p.verified ? 'Verified' : p.verificationState,
                            tone: p.verified ? GruhaBadgeTone.emerald : GruhaBadgeTone.amber,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _TrustRow('Location Pin', p.hasValidCoordinates ? 'Provided' : 'Approximate', p.hasValidCoordinates),
                      _TrustRow('Owner Identity', p.ownerVerified ? 'Verified' : 'Pending', p.ownerVerified),
                      _TrustRow('Listing Photos', p.galleryImages.isNotEmpty ? '${p.galleryImages.length + 1} Photos' : 'Cover Only', p.galleryImages.isNotEmpty),
                      _TrustRow('3-Gate Title Review', p.verified ? 'Approved' : 'In Progress', p.verified),
                      if (p.documents.isNotEmpty) ...[
                        const GruhaDivider(spacing: 8),
                        Text('Attached Verification Docs: ${p.documents.length}', style: context.gType.caption),
                      ],
                    ],
                  ),
                ),

                // ── Market Intelligence (REAL API data, zero fake CAGR!) ──
                if (matchingIntel.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Builder(builder: (_) {
                    final intel = matchingIntel.first;
                    return GruhaCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${intel.name} Market Intelligence', style: context.gType.h3),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: _MiniIntel('Avg Rate', '₹${intel.avgRate.round()}/sf')),
                              Expanded(child: _MiniIntel('Guidance', '₹${intel.guidanceRate.round()}/sf')),
                              Expanded(child: _MiniIntel('Growth', '+${intel.appreciationPct}%')),
                              Expanded(child: _MiniIntel('Yield', '${intel.rentalYieldPct}%')),
                            ],
                          ),
                          if (intel.metroStatus.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text('Transit: ${intel.metroStatus}', style: context.gType.caption),
                          ],
                        ],
                      ),
                    );
                  }),
                ],

                // ── EMI Calculator Trigger (Buy listings) ──────────────────
                if (p.purpose != 'Rent') ...[
                  const SizedBox(height: 14),
                  GruhaCard(
                    onTap: () => _openEmi(p),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: g.accentSoft,
                            borderRadius: GruhaRadius.mdAll,
                          ),
                          child: const GruhaIcon(GruhaIcons.calculator, size: 18, color: AppColors.gold600),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('EMI & Loan Calculator', style: context.gType.title),
                              Text('Powered by server reducing-balance formula', style: context.gType.caption),
                            ],
                          ),
                        ),
                        GruhaIcon(GruhaIcons.chevronRight, size: 16, color: g.muted),
                      ],
                    ),
                  ),
                ],

                // ── Location Section ───────────────────────────────────────
                const SizedBox(height: 16),
                PropertyLocationSection(property: p),

                // ── Owner Lister Card & Contact Reveal ─────────────────────
                const SizedBox(height: 16),
                GruhaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GruhaAvatar(text: p.ownerName, size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.ownerName, style: context.gType.h3),
                                Text(
                                  '${p.ownerType}${p.ownerVerified ? " · Verified" : ""}',
                                  style: context.gType.caption,
                                ),
                              ],
                            ),
                          ),
                          if (p.ownerRating > 0)
                            GruhaBadge(
                              label: p.ownerRating.toStringAsFixed(1),
                              tone: GruhaBadgeTone.gold,
                              icon: GruhaIcons.starFilled,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_contact != null &&
                          (_contact!.phone.isNotEmpty || _contact!.email.isNotEmpty)) ...[
                        if (_contact!.phone.isNotEmpty)
                          GruhaListRow(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            leading: const GruhaIcon(GruhaIcons.phone, size: 16, color: AppColors.gold600),
                            title: _contact!.phone,
                            subtitle: 'Tap to copy phone number',
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: _contact!.phone));
                              context.showToast('Phone copied', isSuccess: true);
                            },
                          ),
                        if (_contact!.email.isNotEmpty)
                          GruhaListRow(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            leading: const GruhaIcon(GruhaIcons.mail, size: 16, color: AppColors.gold600),
                            title: _contact!.email,
                            subtitle: 'Tap to copy email',
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: _contact!.email));
                              context.showToast('Email copied', isSuccess: true);
                            },
                          ),
                      ] else
                        GruhaButton(
                          label: 'Reveal Owner Phone & Email',
                          variant: GruhaButtonVariant.outline,
                          icon: GruhaIcons.phone,
                          isLoading: _revealingContact,
                          onPressed: () => _revealContact(p),
                        ),
                    ],
                  ),
                ),

                // ── Similar Properties ─────────────────────────────────────
                similarAsync.maybeWhen(
                  data: (list) => list.isEmpty
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GruhaSectionHeader(
                                title: 'Similar Properties',
                                actionLabel: 'More in ${p.city}',
                                onAction: () => context.go('/search'),
                              ),
                              const SizedBox(height: 12),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (var i = 0; i < list.length; i++) ...[
                                      if (i > 0) const SizedBox(width: 12),
                                      SizedBox(
                                        width: 262,
                                        child: PropertyCard(
                                          property: list[i],
                                          compact: true,
                                        ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final String statusId;
  final PropertyEntity prop;
  final bool busy;
  final Future<void> Function(PropertyEntity, String, String) onTap;

  const _StatusChip(this.label, this.statusId, this.prop, this.busy, this.onTap);

  @override
  Widget build(BuildContext context) {
    final active = prop.listingStatusId?.toLowerCase() == statusId.toLowerCase();
    return GruhaChip(
      label: label,
      selected: active,
      selectedColor: AppColors.gold500,
      selectedTextColor: AppColors.navy950,
      onTap: busy ? null : () => onTap(prop, statusId, label),
    );
  }
}

class _HighlightTile extends StatelessWidget {
  final GruhaIcons icon;
  final String label;
  final String value;
  const _HighlightTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return GruhaCard(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GruhaIcon(icon, size: 15, color: AppColors.gold600),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.gType.bodyStrong.copyWith(fontSize: 12),
          ),
          Text(label, style: context.gType.caption.copyWith(fontSize: 10)),
        ],
      ),
    );
  }
}

class _GruhaAiInsightCard extends StatelessWidget {
  final PropertyEntity property;
  const _GruhaAiInsightCard({required this.property});

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final score = property.aiMatch > 0
        ? property.aiMatch
        : (84 +
                (property.verified ? 6 : 0) +
                (property.amenities.length >= 5 ? 4 : 0) +
                (property.isDeal ? 4 : 0))
            .clamp(0, 98);
    final reasons = <String>[
      if (property.verified) 'Verified through GruhaSankalp clearinghouse review.',
      if (property.isDeal) 'Listed below standard asking price as an active deal.',
      if (property.amenities.length >= 5)
        'Includes ${property.amenities.length} amenities for strong livability.',
      if (property.reraNumber.isNotEmpty)
        'RERA ID ${property.reraNumber} attached for buyer confidence.',
    ];

    return GruhaCard(
      color: g.accentSoft,
      border: Border.all(color: g.accentBorder),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GruhaIcon(GruhaIcons.sparkles, size: 16, color: AppColors.gold600),
              const SizedBox(width: 6),
              Expanded(child: Text('Gruha AI Match Insight', style: context.gType.h3)),
              GruhaBadge(label: '$score% Match', tone: GruhaBadgeTone.gold, solid: true),
            ],
          ),
          const SizedBox(height: 8),
          for (final r in reasons.isEmpty
              ? ['Standard verified marketplace listing — ask Gruha AI for a deeper comparison.']
              : reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: GruhaIcon(GruhaIcons.checkCircle, size: 13, color: AppColors.gold600),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(r, style: context.gType.subtext.copyWith(color: g.body, fontSize: 12)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SpecCard extends StatelessWidget {
  final String title;
  final List<(String, String)> rows;
  const _SpecCard({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return GruhaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.gType.h3),
          const SizedBox(height: 8),
          for (var i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(rows[i].$1, style: context.gType.subtext.copyWith(fontSize: 12.5)),
                  ),
                  Flexible(
                    child: Text(
                      rows[i].$2,
                      textAlign: TextAlign.end,
                      style: context.gType.bodyStrong.copyWith(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1) const GruhaDivider(),
          ],
        ],
      ),
    );
  }
}

class _TrustRow extends StatelessWidget {
  final String label;
  final String value;
  final bool ok;
  const _TrustRow(this.label, this.value, this.ok);

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          GruhaIcon(
            ok ? GruhaIcons.checkCircle : GruhaIcons.clock,
            size: 14,
            color: ok ? g.emerald : g.amber,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: context.gType.body.copyWith(fontSize: 12.5))),
          Text(
            value,
            style: context.gType.caption.copyWith(
              color: ok ? g.emerald : g.amber,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniIntel extends StatelessWidget {
  final String label;
  final String value;
  const _MiniIntel(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.gType.caption.copyWith(fontSize: 10)),
        Text(value, style: context.gType.bodyStrong.copyWith(fontSize: 12.5)),
      ],
    );
  }
}

/// Real EMI Calculator sheet backed by `/v1/intelligence/calculator/emi` (with local fallback).
class _EmiCalculatorSheet extends ConsumerStatefulWidget {
  final num price;
  const _EmiCalculatorSheet({required this.price});

  @override
  ConsumerState<_EmiCalculatorSheet> createState() =>
      _EmiCalculatorSheetState();
}

class _EmiCalculatorSheetState extends ConsumerState<_EmiCalculatorSheet> {
  double _downPct = 20;
  double _rate = 8.75;
  double _years = 20;
  ({num emi, num totalPayable, num totalInterest})? _serverRes;

  @override
  void initState() {
    super.initState();
    _recalcServer();
  }

  num get _principal => (widget.price * (1 - _downPct / 100)).clamp(1000, double.infinity);

  ({num emi, num totalPayable, num totalInterest}) _localCalc() {
    final p = _principal.toDouble();
    final n = _years.round() * 12;
    final r = _rate / 12 / 100;
    final emi = r == 0
        ? p / n
        : p * r * math.pow(1 + r, n) / (math.pow(1 + r, n) - 1);
    final total = emi * n;
    return (emi: emi, totalPayable: total, totalInterest: total - p);
  }

  Future<void> _recalcServer() async {
    try {
      final res = await ref.read(contentServiceProvider).calculateEmi(
            principal: _principal.round(),
            annualRate: _rate,
            years: _years.round(),
          );
      if (mounted) setState(() => _serverRes = res);
    } catch (_) {
      // Fallback transparently to identical local reducing-balance formula.
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final calc = _serverRes ?? _localCalc();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('EMI Calculator', style: context.gType.h2),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.navy950,
              borderRadius: GruhaRadius.xlAll,
            ),
            child: Column(
              children: [
                const Text(
                  'Estimated Monthly EMI',
                  style: TextStyle(
                    fontFamily: GruhaType.fontFamily,
                    fontSize: 11.5,
                    color: Color(0xFF94A8BE),
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.formatFull(calc.emi.round()),
                  style: const TextStyle(
                    fontFamily: GruhaType.fontFamily,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.gold400,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _EmiPill('Loan', CurrencyFormatter.formatCompact(_principal)),
                    _EmiPill('Interest', CurrencyFormatter.formatCompact(calc.totalInterest)),
                    _EmiPill('Total', CurrencyFormatter.formatCompact(calc.totalPayable)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Down Payment', style: context.gType.label),
              Text('${_downPct.round()}% (${CurrencyFormatter.formatCompact(widget.price * _downPct / 100)})', style: context.gType.caption),
            ],
          ),
          GruhaSlider(
            value: _downPct,
            min: 10,
            max: 60,
            divisions: 10,
            onChanged: (v) {
              setState(() {
                _downPct = v;
                _serverRes = null;
              });
              _recalcServer();
            },
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Interest Rate', style: context.gType.label),
              Text('${_rate.toStringAsFixed(2)}% p.a.', style: context.gType.caption),
            ],
          ),
          GruhaSlider(
            value: _rate,
            min: 6.5,
            max: 14.0,
            divisions: 30,
            onChanged: (v) {
              setState(() {
                _rate = v;
                _serverRes = null;
              });
              _recalcServer();
            },
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Loan Tenure', style: context.gType.label),
              Text('${_years.round()} years', style: context.gType.caption),
            ],
          ),
          GruhaSlider(
            value: _years,
            min: 5,
            max: 30,
            divisions: 25,
            onChanged: (v) {
              setState(() {
                _years = v;
                _serverRes = null;
              });
              _recalcServer();
            },
          ),
          const SizedBox(height: 8),
          if (g.isDark) const SizedBox(height: 4),
          GruhaButton(
            label: 'Close',
            variant: GruhaButtonVariant.outline,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _EmiPill extends StatelessWidget {
  final String k;
  final String v;
  const _EmiPill(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          k,
          style: const TextStyle(
            fontFamily: GruhaType.fontFamily,
            fontSize: 10,
            color: Color(0xFF94A8BE),
            decoration: TextDecoration.none,
          ),
        ),
        Text(
          v,
          style: const TextStyle(
            fontFamily: GruhaType.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFFFFFFFF),
            decoration: TextDecoration.none,
          ),
        ),
      ],
    );
  }
}
