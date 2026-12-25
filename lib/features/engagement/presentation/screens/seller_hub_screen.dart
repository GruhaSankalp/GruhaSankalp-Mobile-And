import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../content/data/content_service.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/exceptions/app_exceptions.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../properties/domain/entities/property_entity.dart';
import '../../../properties/presentation/providers/property_provider.dart';
import '../../data/engagement_service.dart';
import '../widgets/edit_listing_sheet.dart';

/// Seller & Landlord Hub matching web `/seller`.
/// Features: live stats, own listings, 3-gate verification modal (Gate 1/2
/// decisions for Agents + Document upload via backend `/uploads/images?kind=documents`),
/// Spotlight / VideoBadge / Homepage promotions, and Delete.
class SellerHubScreen extends ConsumerWidget {
  const SellerHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;

    if (user == null || !user.isLister) {
      return GruhaScaffold(
        topBar: const GruhaTopBar(title: 'Seller & Landlord Hub'),
        body: GruhaEmptyState(
          icon: GruhaIcons.briefcase,
          title: 'Lister Account Required',
          message:
              'Switch to Owner, Agent, or Builder role in Profile to manage listings, promotions, and verification gates.',
          actionLabel: user == null ? 'Sign In' : 'Open Profile',
          onAction: () => context.push(user == null ? '/login' : '/profile'),
        ),
      );
    }

    final statsAsync = ref.watch(sellerStatsProvider);
    final propsAsync = ref.watch(sellerPropertiesProvider);

    return GruhaScaffold(
      topBar: GruhaTopBar(
        title: 'Seller & Landlord Hub',
        subtitle: '${user.roleName ?? "Lister"} Workspace',
        actions: [
          GruhaIconButton(
            icon: GruhaIcons.plus,
            size: 34,
            iconSize: 16,

            onPressed: () => context.push('/post-property'),
            semanticLabel: 'Post Property',
          ),
        ],
      ),
      body: GruhaPullToRefresh(
        onRefresh: () async {
          ref.invalidate(sellerStatsProvider);
          ref.invalidate(sellerPropertiesProvider);
          await ref.read(sellerPropertiesProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            statsAsync.when(
              loading: () => const Row(
                children: [
                  Expanded(child: GruhaShimmer(height: 76)),
                  SizedBox(width: 8),
                  Expanded(child: GruhaShimmer(height: 76)),
                ],
              ),
              error: (_, __) => const SizedBox.shrink(),
              data: (s) => GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.1,
                children: [
                  _MetricTile(
                    label: 'Listings',
                    value: '${s.activeListings}',
                    icon: GruhaIcons.home,
                  ),
                  _MetricTile(
                    label: 'Total Views',
                    value: '${s.totalViews}',
                    icon: GruhaIcons.eye,
                  ),
                  _MetricTile(
                    label: 'Enquiries',
                    value: '${s.enquiries}',
                    icon: GruhaIcons.messageSquare,
                  ),
                  _MetricTile(
                    label: 'Site Visits',
                    value: '${s.visits}',
                    icon: GruhaIcons.calendar,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GruhaSectionHeader(
              title: 'My Listings',
              actionLabel: 'Post New',
              onAction: () => context.push('/post-property'),
            ),
            const SizedBox(height: 12),
            propsAsync.when(
              loading: () => const GruhaLoadingView(message: 'Loading listings…'),
              error: (_, __) => GruhaErrorView(
                message: 'Could not load your properties.',
                onRetry: () => ref.invalidate(sellerPropertiesProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return GruhaEmptyState(
                    icon: GruhaIcons.home,
                    title: 'No listings posted yet',
                    message:
                        'Publish your first property to start receiving verified buyer leads.',
                    actionLabel: 'Post Property',
                    onAction: () => context.push('/post-property'),
                  );
                }
                return Column(
                  children: [
                    for (final p in list) ...[
                      _SellerListingCard(
                        item: p,
                        isAgentOrAdmin: user.isAgentOrAdmin,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final GruhaIcons icon;
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return GruhaCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: g.accentSoft,
              borderRadius: GruhaRadius.mdAll,
            ),
            child: GruhaIcon(icon, size: 16, color: AppColors.steel),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: context.gType.h2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerListingCard extends ConsumerWidget {
  final SellerPropertyItem item;
  final bool isAgentOrAdmin;

  const _SellerListingCard({
    required this.item,
    required this.isAgentOrAdmin,
  });

  void _openPromote(BuildContext context) {
    showGruhaSheet(
      context,
      builder: (_) => _PromoteSheet(propertyId: item.id, title: item.title),
    );
  }

  void _openVerification(BuildContext context) {
    showGruhaSheet(
      context,
      maxHeightFactor: 0.88,
      builder: (_) => _VerificationSheet(
        propertyId: item.id,
        title: item.title,
        isAgentOrAdmin: isAgentOrAdmin,
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showGruhaConfirm(
      context,
      title: 'Delete Listing?',
      message: 'Remove "${item.title}" permanently from GruhaSankalp?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(propertyRemoteDataSourceProvider).deleteProperty(item.id);
      ref.invalidate(sellerPropertiesProvider);
      ref.invalidate(sellerStatsProvider);
      if (context.mounted) {
        context.showToast('Listing deleted', isSuccess: true);
      }
    } catch (e) {
      if (context.mounted) {
        context.showToast(
          e is AppException ? e.message : 'Could not delete listing.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maps = ref.watch(lookupMapsProvider).valueOrNull;
    final statusLabel = maps?.statuses[item.statusId.toLowerCase()] ??
        _fallbackStatus(item.statusId);
    final isVerified = statusLabel.toLowerCase() == 'verified';
    final tone = isVerified
        ? GruhaBadgeTone.emerald
        : statusLabel.toLowerCase().contains('reject')
            ? GruhaBadgeTone.danger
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
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.gType.h3,
                ),
              ),
              const SizedBox(width: 8),
              GruhaBadge(
                label: statusLabel.replaceAllMapped(
                    RegExp(r'(?<=[a-z])[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}'),
                tone: tone,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                CurrencyFormatter.formatCompact(item.price),
                style: context.gType.bodyStrong.copyWith(color: AppColors.steel),
              ),
              const SizedBox(width: 14),
              GruhaIcon(GruhaIcons.eye, size: 13, color: context.gruha.muted),
              const SizedBox(width: 4),
              Text('${item.viewCount}', style: context.gType.caption),
              const SizedBox(width: 12),
              GruhaIcon(
                GruhaIcons.messageSquare,
                size: 13,
                color: context.gruha.muted,
              ),
              const SizedBox(width: 4),
              Text('${item.enquiryCount}', style: context.gType.caption),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GruhaButton(
                label: 'View',
                variant: GruhaButtonVariant.outline,
                size: GruhaButtonSize.sm,
                expand: false,
                icon: GruhaIcons.externalLink,
                onPressed: () => context.push('/properties/${item.id}'),
              ),
              GruhaButton(
                label: 'Edit',
                variant: GruhaButtonVariant.outline,
                size: GruhaButtonSize.sm,
                expand: false,
                onPressed: () => EditListingSheet.show(context, item.id),
              ),
              GruhaButton(
                label: isVerified ? 'Promote' : 'Verification',
                variant: isVerified
                    ? GruhaButtonVariant.gold
                    : GruhaButtonVariant.primary,
                size: GruhaButtonSize.sm,
                expand: false,
                icon: isVerified ? GruhaIcons.zap : GruhaIcons.shieldCheck,
                onPressed: () => isVerified
                    ? _openPromote(context)
                    : _openVerification(context),
              ),
              if (isVerified)
                GruhaButton(
                  label: 'Audit',
                  variant: GruhaButtonVariant.secondary,
                  size: GruhaButtonSize.sm,
                  expand: false,
                  icon: GruhaIcons.fileText,
                  onPressed: () => _openVerification(context),
                ),
              GruhaIconButton(
                icon: GruhaIcons.trash,
                size: 34,
                iconSize: 15,
                color: context.gruha.danger,
                onPressed: () => _delete(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fallbackStatus(String id) => switch (id) {
        ListingStatusIds.verified => 'Verified',
        ListingStatusIds.pending => 'Pending',
        ListingStatusIds.rejected => 'Rejected',
        ListingStatusIds.sold => 'Sold',
        ListingStatusIds.rented => 'Rented',
        ListingStatusIds.draft => 'Draft',
        ListingStatusIds.expired => 'Expired',
        _ => 'Pending',
      };
}

class _PromoteSheet extends ConsumerStatefulWidget {
  final String propertyId;
  final String title;
  const _PromoteSheet({required this.propertyId, required this.title});

  @override
  ConsumerState<_PromoteSheet> createState() => _PromoteSheetState();
}

class _PromoteSheetState extends ConsumerState<_PromoteSheet> {
  static const _types = [
    ('Spotlight', 1999, 'Priority placement in search results'),
    ('VideoBadge', 999, 'High-visibility featured badge'),
    ('Homepage', 4999, 'Pinned on GruhaSankalp home carousel'),
  ];
  String _selectedType = 'Spotlight';
  int _days = 7;
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      // Online payment is not connected yet, so the team completes promotions.
      final user = ref.read(authNotifierProvider).user!;
      await ref.read(contentServiceProvider).createSupportTicket(
            name: user.fullName ?? user.phoneNumber,
            email: (user.email ?? '').isEmpty ? 'Not provided' : user.email!,
            subject: 'Promotion request: $_selectedType',
            message:
                'Please promote "${widget.title}" (${widget.propertyId}) as $_selectedType for $_days days. Phone: ${user.phoneNumber}',
          );
      if (!mounted) return;
      context.showToast('Request sent. Our team will contact you.',
          isSuccess: true);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      context.showToast(
        e is AppException ? e.message : 'Promotion failed.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final perDay = _types.firstWhere((t) => t.$1 == _selectedType).$2;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Promote Listing', style: context.gType.h2),
          Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.gType.subtext,
          ),
          const SizedBox(height: 14),
          for (final t in _types) ...[
            GruhaSurface(
              onTap: () => setState(() => _selectedType = t.$1),
              color: _selectedType == t.$1 ? g.accentSoft : g.subtle,
              border: Border.all(
                color: _selectedType == t.$1 ? AppColors.steel : g.border,
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.$1, style: context.gType.title),
                        Text(t.$3, style: context.gType.caption),
                      ],
                    ),
                  ),
                  Text(
                    '₹${t.$2}/day',
                    style: context.gType.bodyStrong
                        .copyWith(color: AppColors.steel),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 6),
          Text('Duration: $_days days', style: context.gType.label),
          const SizedBox(height: 6),
          Row(
            children: [3, 7, 14, 30]
                .map((d) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GruhaChip(
                        label: '$d days',
                        selected: _days == d,
                        onTap: () => setState(() => _days = d),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          GruhaButton(
            label: 'Request promotion (${CurrencyFormatter.formatFull(perDay * _days)})',
            variant: GruhaButtonVariant.gold,
            icon: GruhaIcons.zap,
            isLoading: _loading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _VerificationSheet extends ConsumerStatefulWidget {
  final String propertyId;
  final String title;
  final bool isAgentOrAdmin;

  const _VerificationSheet({
    required this.propertyId,
    required this.title,
    required this.isAgentOrAdmin,
  });

  @override
  ConsumerState<_VerificationSheet> createState() => _VerificationSheetState();
}

class _VerificationSheetState extends ConsumerState<_VerificationSheet> {
  static const _docTypes = [
    'Ownership Proof',
    'RERA Certificate',
    'Tax Receipt',
    'Encumbrance Certificate',
    'Other',
  ];
  String _docType = _docTypes.first;
  final _reasonC = TextEditingController();
  bool _busy = false;

  /// The server accepts documents only after the team has asked for them.
  static bool _awaitingDocuments(String? status) =>
      _statusIs(status, 'documentspending');

  static bool _statusIs(String? status, String name) =>
      status?.replaceAll(' ', '').toLowerCase() == name;

  @override
  void dispose() {
    _reasonC.dispose();
    super.dispose();
  }

  Future<void> _submitDocument() async {
    final picked = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Documents',
          extensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
          mimeTypes: ['application/pdf', 'image/jpeg', 'image/png', 'image/webp'],
          uniformTypeIdentifiers: ['com.adobe.pdf', 'public.image'],
        ),
      ],
    );
    final path = picked?.path;
    if (path == null || !mounted) return;
    final file = File(path);
    if (file.lengthSync() > 10 * 1000 * 1000) {
      context.showToast('Choose a file smaller than 10 MB', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final uploaded = await ref
          .read(engagementServiceProvider)
          .uploadFiles([file], kind: 'documents', propertyId: widget.propertyId);
      if (uploaded.isEmpty) {
        throw AppException(message: 'Upload returned no file');
      }
      await ref.read(engagementServiceProvider).addDocuments(
        widget.propertyId,
        [(documentType: _docType, fileUrl: uploaded.first)],
      );
      ref.invalidate(propertyDetailProvider(widget.propertyId));
      ref.invalidate(sellerPropertiesProvider);
      if (!mounted) return;
      setState(() => _busy = false);
      context.showToast('Document attached', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showToast(
        e is AppException ? e.message : 'Could not submit document.',
        isError: true,
      );
    }
  }

  Future<void> _gateDecision({
    required bool gate2,
    required String decision,
  }) async {
    final reason = _reasonC.text.trim();
    if (reason.isEmpty) {
      context.showToast('Please enter a review reason', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final svc = ref.read(engagementServiceProvider);
      if (gate2) {
        await svc.gate2Decision(widget.propertyId,
            decision: decision, reason: reason);
      } else {
        await svc.gate1Decision(widget.propertyId,
            decision: decision, reason: reason);
      }
      ref.invalidate(propertyDetailProvider(widget.propertyId));
      ref.invalidate(sellerPropertiesProvider);
      if (!mounted) return;
      _reasonC.clear();
      setState(() => _busy = false);
      context.showToast('Decision recorded: $decision', isSuccess: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.showToast(
        e is AppException ? e.message : 'Could not record decision.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncDetail = ref.watch(propertyDetailProvider(widget.propertyId));
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('3-Gate Verification', style: context.gType.h2),
          Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.gType.subtext,
          ),
          const SizedBox(height: 12),
          Flexible(
            child: asyncDetail.when(
              loading: () =>
                  const GruhaLoadingView(message: 'Loading audit trail…'),
              error: (_, __) => const GruhaErrorView(
                message: 'Could not load property verification state.',
              ),
              data: (prop) => SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GruhaBadge(
                      label: prop.verified
                          ? 'Verified'
                          : (prop.listingStatusName ?? prop.verificationState),
                      tone: prop.verified
                          ? GruhaBadgeTone.emerald
                          : GruhaBadgeTone.amber,
                      icon: GruhaIcons.shieldCheck,
                    ),
                    const SizedBox(height: 12),
                    if (prop.reviewHistory.isNotEmpty) ...[
                      Text('Review History', style: context.gType.label),
                      const SizedBox(height: 6),
                      for (final ev in prop.reviewHistory)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GruhaCard(
                            color: context.gruha.subtle,
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${ev.stage} · ${ev.decision}',
                                  style: context.gType.bodyStrong
                                      .copyWith(fontSize: 12.5),
                                ),
                                if (ev.reason.isNotEmpty)
                                  Text(
                                    ev.reason,
                                    style: context.gType.subtext
                                        .copyWith(fontSize: 12),
                                  ),
                                Text(
                                  '${ev.actorName} (${ev.actorRole})',
                                  style: context.gType.caption,
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                    if (prop.documents.isNotEmpty) ...[
                      Text(
                        'Attached Documents (${prop.documents.length})',
                        style: context.gType.label,
                      ),
                      const SizedBox(height: 6),
                      for (final d in prop.documents)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: GruhaCard(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                const GruhaIcon(
                                  GruhaIcons.fileText,
                                  size: 15,
                                  color: AppColors.steel,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    d.documentType,
                                    style: context.gType.bodyStrong
                                        .copyWith(fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                    ],
                    const GruhaDivider(),
                    const SizedBox(height: 12),
                    if (_awaitingDocuments(prop.listingStatusName)) ...[
                      Text('Upload Verification Document',
                          style: context.gType.label),
                      const SizedBox(height: 8),
                      GruhaDropdownField<String>(
                        hint: 'Document type',
                        value: _docType,
                        items: _docTypes,
                        itemLabel: (d) => d,
                        onChanged: (d) => setState(() => _docType = d),
                      ),
                      const SizedBox(height: 8),
                      GruhaButton(
                        label: 'Choose file & upload',
                        size: GruhaButtonSize.sm,
                        icon: GruhaIcons.upload,
                        isLoading: _busy,
                        onPressed: _submitDocument,
                      ),
                    ] else
                      Text(
                        prop.verified
                            ? 'This listing is verified. No documents are needed.'
                            : 'Your listing is with our team. You can upload documents here once we ask for them.',
                        style: context.gType.subtext,
                      ),
                    if (widget.isAgentOrAdmin &&
                        (_statusIs(prop.listingStatusName, 'pending') ||
                            _statusIs(prop.listingStatusName, 'pendingdocumentreview'))) ...[
                      const SizedBox(height: 16),
                      const GruhaDivider(),
                      const SizedBox(height: 12),
                      Text('Agent Gate Review', style: context.gType.label),
                      const SizedBox(height: 6),
                      GruhaTextField(
                        controller: _reasonC,
                        hint: 'Enter review notes / reason…',
                        minLines: 2,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 10),
                      if (_statusIs(prop.listingStatusName, 'pending'))
                        GruhaButton(
                          label: 'Request documents',
                          size: GruhaButtonSize.sm,
                          variant: GruhaButtonVariant.outline,
                          isLoading: _busy,
                          onPressed: () => _gateDecision(
                            gate2: false,
                            decision: 'RequestDocuments',
                          ),
                        )
                      else
                        GruhaButton(
                          label: 'Approve documents',
                          size: GruhaButtonSize.sm,
                          isLoading: _busy,
                          onPressed: () => _gateDecision(
                            gate2: true,
                            decision: 'Approve',
                          ),
                        ),
                      const SizedBox(height: 8),
                      GruhaButton(
                        label: 'Reject Listing',
                        size: GruhaButtonSize.sm,
                        variant: GruhaButtonVariant.danger,
                        isLoading: _busy,
                        onPressed: () => _gateDecision(
                          gate2: _statusIs(
                              prop.listingStatusName, 'pendingdocumentreview'),
                          decision: 'Reject',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
