import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/ui/gruha_ui.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/engagement_service.dart';

class NotificationsSheet extends ConsumerStatefulWidget {
  const NotificationsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showGruhaSheet(
      context,
      maxHeightFactor: 0.78,
      builder: (_) => const NotificationsSheet(),
    );
  }

  @override
  ConsumerState<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends ConsumerState<NotificationsSheet> {
  Future<void> _markRead(NotificationItem item) async {
    if (item.isRead) return;
    Haptics.selection();
    try {
      await ref.read(engagementServiceProvider).markNotificationRead(item.id);
      ref.invalidate(myNotificationsProvider);
    } catch (_) {
      if (!mounted) return;
      context.showToast('Could not mark notification as read', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final authed = ref.watch(authNotifierProvider).isAuthenticated;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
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
                    Text('Notifications', style: context.gType.h2),
                    Text(
                      authed
                          ? 'Updates on visits, enquiries & verification'
                          : 'Sign in to receive real-time alerts',
                      style: context.gType.caption,
                    ),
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
          const GruhaDivider(),
          const SizedBox(height: 10),
          if (!authed) ...[
            _StaticNotifRow(
              icon: GruhaIcons.shieldCheck,
              title: 'Welcome to GruhaSankalp',
              message:
                  'Browse verified properties, plots, PGs, and builder townships across India.',
              tone: GruhaBadgeTone.emerald,
            ),
            const SizedBox(height: 8),
            _StaticNotifRow(
              icon: GruhaIcons.sparkles,
              title: 'Meet Gruha AI',
              message:
                  'Ask Gruha AI to shortlist properties, compare localities, or check stamp duty.',
              tone: GruhaBadgeTone.gold,
            ),
            const SizedBox(height: 14),
            GruhaButton(
              label: 'Sign In for Live Alerts',
              icon: GruhaIcons.lock,
              onPressed: () {
                Navigator.of(context).pop();
                context.push('/login');
              },
            ),
          ] else
            Flexible(
              child: ref.watch(myNotificationsProvider).when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: GruhaLoadingView(message: 'Loading updates…'),
                    ),
                    error: (e, _) => GruhaErrorView(
                      message: 'Could not load notifications.',
                      onRetry: () => ref.invalidate(myNotificationsProvider),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return const GruhaEmptyState(
                          icon: GruhaIcons.bell,
                          title: 'All caught up',
                          message:
                              'You have no new notifications right now.',
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final n = items[idx];
                          final (icon, tone) = switch (n.type.toLowerCase()) {
                            'visit' => (GruhaIcons.calendar, GruhaBadgeTone.info),
                            'enquiry' => (
                                GruhaIcons.messageSquare,
                                GruhaBadgeTone.gold
                              ),
                            'verification' => (
                                GruhaIcons.shieldCheck,
                                GruhaBadgeTone.emerald
                              ),
                            _ => (GruhaIcons.bell, GruhaBadgeTone.navy),
                          };
                          final bg = n.isRead ? g.surface : g.accentSoft;
                          final borderColor =
                              n.isRead ? g.border : g.accentBorder;

                          return GruhaSurface(
                            onTap: () => _markRead(n),
                            color: bg,
                            borderRadius: GruhaRadius.lgAll,
                            border: Border.all(color: borderColor),
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _ToneIcon(icon: icon, tone: tone),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              n.title,
                                              style: context.gType.bodyStrong
                                                  .copyWith(fontSize: 13),
                                            ),
                                          ),
                                          if (!n.isRead)
                                            Container(
                                              width: 7,
                                              height: 7,
                                              decoration: BoxDecoration(
                                                color: g.accent,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        n.message,
                                        style: context.gType.subtext
                                            .copyWith(fontSize: 12),
                                      ),
                                      if (n.createdAt != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          _relTime(n.createdAt!),
                                          style: context.gType.caption,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
            ),
        ],
      ),
    );
  }

  String _relTime(DateTime dt) {
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _StaticNotifRow extends StatelessWidget {
  final GruhaIcons icon;
  final String title;
  final String message;
  final GruhaBadgeTone tone;

  const _StaticNotifRow({
    required this.icon,
    required this.title,
    required this.message,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: g.subtle,
        borderRadius: GruhaRadius.lgAll,
        border: Border.all(color: g.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ToneIcon(icon: icon, tone: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: context.gType.bodyStrong.copyWith(fontSize: 13)),
                const SizedBox(height: 2),
                Text(message,
                    style: context.gType.subtext.copyWith(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToneIcon extends StatelessWidget {
  final GruhaIcons icon;
  final GruhaBadgeTone tone;
  const _ToneIcon({required this.icon, required this.tone});

  @override
  Widget build(BuildContext context) {
    final g = context.gruha;
    final (bg, fg) = switch (tone) {
      GruhaBadgeTone.emerald => (g.emeraldSoft, g.emerald),
      GruhaBadgeTone.gold => (g.accentSoft, g.accent),
      GruhaBadgeTone.info => (g.infoSoft, g.info),
      _ => (g.subtle, g.heading),
    };
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: GruhaRadius.mdAll,
      ),
      child: GruhaIcon(icon, size: 16, color: fg),
    );
  }
}
